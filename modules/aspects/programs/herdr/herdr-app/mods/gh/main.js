// GitHub pull requests and issues for the focused repository, through the gh CLI.
// A layout props { repo: "owner/name" } pins the repository; otherwise it follows the
// focused terminal's folder, then the active space's folder.
import { View, div } from "gpui-kit";
import { v_flex, h_flex, Input, InputState } from "gpui-base";
import { exec, spaces, focused, theme, run, props } from "herdr";

const LIMIT = 30;

function rel(iso) {
  const d = Date.parse(iso);
  if (!d) return "";
  const s = Math.max(0, (Date.now() - d) / 1000);
  if (s < 60) return "now";
  if (s < 3600) return `${Math.floor(s / 60)}m`;
  if (s < 86400) return `${Math.floor(s / 3600)}h`;
  if (s < 2592000) return `${Math.floor(s / 86400)}d`;
  return new Date(d).toISOString().slice(0, 10);
}

function firstLine(text) {
  return (text ?? "").trim().split("\n").find(Boolean) ?? "";
}

export default class GitHub extends View {
  init(_props, cx) {
    this.tab = localStorage.getItem("gh.tab") === "issues" ? "issues" : "prs";
    this.filter = "";
    this.input = InputState.new({ placeholder: "Filter title or number" });
    this.input.on("change", (_e, cx) => {
      this.filter = this.input.value();
      cx.notify();
    });
    this.prs = null;
    this.issues = null;
    this.repo = null;
    this.error = null;
    this.loading = false;
    this.busy = false;
    this.queued = false;
    this.said = "";
    this.context = null;
    this.at = 0;
    this.maybeRefresh(cx);
    cx.timer.every(15000, (cx) => this.maybeRefresh(cx));
  }

  location() {
    const space = spaces().find((s) => s.active);
    const pinned = typeof props()?.repo === "string" && props().repo.trim() ? props().repo.trim() : null;
    return {
      cwd: focused()?.cwd || null,
      folder: space?.folder || null,
      on: space?.machine ?? null,
      pinned,
    };
  }

  maybeRefresh(cx) {
    const { cwd, folder, on, pinned } = this.location();
    const key = `${on ?? ""}|${pinned ?? ""}|${cwd ?? ""}|${folder ?? ""}`;
    if (key === this.context && Date.now() - this.at < 60000) return;
    this.refresh(cx);
  }

  refresh(cx) {
    if (this.busy) {
      this.queued = true;
      return;
    }
    const { cwd, folder, on, pinned } = this.location();
    const context = `${on ?? ""}|${pinned ?? ""}|${cwd ?? ""}|${folder ?? ""}`;
    // The pane's folder first; the space's folder covers a shell that wandered out of the repo.
    const dirs = [];
    for (const dir of [pinned ? cwd || folder : cwd, folder]) {
      if (dir && !dirs.includes(dir)) dirs.push(dir);
    }
    if (!dirs.length && !pinned) {
      this.context = context;
      this.error = "Open a terminal in a GitHub repository.";
      this.repo = null;
      this.prs = this.issues = null;
      cx.notify();
      return;
    }
    this.busy = true;
    this.loading = true;
    this.error = null;
    this.said = "";
    cx.spawn(async (cx) => {
      try {
        let dir = dirs[0] ?? null;
        let view = null;
        let last = "Not a GitHub repository";
        for (const candidate of dirs.length ? dirs : [null]) {
          try {
            const r = await exec("gh", ["repo", "view", ...(pinned ? [pinned] : []), "--json", "nameWithOwner"], { cwd: candidate, on });
            if (r.code === 0) {
              view = r;
              dir = candidate;
              break;
            }
            last = firstLine(r.stderr) || "Not a GitHub repository";
          } catch (e) {
            last = e?.message ? String(e.message) : String(e);
          }
        }
        if (!view) throw new Error(last);
        const repo = JSON.parse(view.stdout).nameWithOwner;
        const ref = ["--repo", repo];
        const [pr, issue] = await Promise.all([
          exec("gh", ["pr", "list", ...ref, "--limit", String(LIMIT), "--json",
            "number,title,isDraft,reviewDecision,updatedAt,author,headRefName"], { cwd: dir, on }),
          exec("gh", ["issue", "list", ...ref, "--limit", String(LIMIT), "--json",
            "number,title,updatedAt,author,labels"], { cwd: dir, on }),
        ]);
        if (pr.code !== 0) throw new Error(firstLine(pr.stderr) || "gh pr list failed");
        if (issue.code !== 0) throw new Error(firstLine(issue.stderr) || "gh issue list failed");
        this.repo = repo;
        this.cwd = dir;
        this.on = on;
        this.prs = JSON.parse(pr.stdout);
        this.issues = JSON.parse(issue.stdout);
        this.context = context;
        this.at = Date.now();
      } catch (e) {
        this.context = context;
        this.at = Date.now();
        this.repo = null;
        this.prs = this.issues = null;
        this.error = e?.message ? String(e.message) : String(e);
      } finally {
        this.busy = false;
        this.loading = false;
        if (this.queued) {
          this.queued = false;
          cx.notify();
          this.refresh(cx);
        } else {
          cx.notify();
        }
      }
    });
  }

  // A new tab keeps `gh pr view` interactive: `o` opens it in the browser, `c` checks out.
  open(kind, n) {
    if (!this.repo) return;
    const what = kind === "pr" ? "PR" : "Issue";
    run("terminal.open", {
      argv: ["gh", kind === "pr" ? "pr" : "issue", "view", String(n), "--repo", this.repo],
      folder: this.cwd ?? undefined,
      place: "tab",
      name: `${what} #${n}`,
    });
  }

  web(kind, n, cx) {
    if (!this.repo) return;
    this.said = "";
    exec("gh", [kind === "pr" ? "pr" : "issue", "view", String(n), "--repo", this.repo, "--web"], {
      cwd: this.cwd,
      on: this.on,
    })
      .then((r) => {
        if (r.code !== 0) this.said = firstLine(r.stderr) || "Could not open the browser";
        cx.notify();
      })
      .catch((e) => {
        this.said = String(e?.message ?? e);
        cx.notify();
      });
  }

  header(t) {
    return h_flex()
      .h(38)
      .px(10)
      .gap(8)
      .items_center()
      .border_b(1)
      .border_color(t.border)
      .child(div().flex_1().truncate().font_semibold().text_color(t.foreground).child(this.repo ?? "GitHub"))
      .when(this.loading, (el) => el.child(div().text_size(10.5).text_color(t.dim).child("loading…")))
      .child(h_flex()
        .id("gh-refresh")
        .h(24)
        .px(8)
        .rounded(6)
        .items_center()
        .flex_none()
        .bg(t.surface)
        .border(1)
        .border_color(t.border)
        .hover((el) => el.bg(t.hover))
        .on_click((_e, cx) => this.refresh(cx))
        .child(div().text_size(10.5).text_color(t.muted).child("Refresh")));
  }

  tabs(t) {
    const item = (id, label, list) => h_flex()
      .id(`gh-tab-${id}`)
      .h(28)
      .px(9)
      .gap(6)
      .rounded(6)
      .items_center()
      .when(this.tab === id, (el) => el.bg(t.raised))
      .hover((el) => el.bg(t.hover))
      .on_click((_e, cx) => {
        this.tab = id;
        localStorage.setItem("gh.tab", id);
        cx.notify();
      })
      .child(div().text_color(this.tab === id ? t.foreground : t.muted).child(label))
      .child(div().text_size(10).text_color(t.dim).child(list ? String(list.length) : "–"));
    return h_flex()
      .px(8)
      .pt(5)
      .pb(3)
      .gap(2)
      .child(item("prs", "Pull requests", this.prs))
      .child(item("issues", "Issues", this.issues));
  }

  search(t) {
    return div()
      .px(8)
      .pb(6)
      .child(div()
        .h(28)
        .px(7)
        .rounded(6)
        .bg(t.surface)
        .border(1)
        .border_color(t.border)
        .child(Input.new(this.input)));
  }

  message(t, text) {
    return v_flex()
      .flex_1()
      .w_full()
      .items_center()
      .justify_center()
      .p(16)
      .child(div().text_size(11.5).text_color(t.muted).child(text));
  }

  openButton(t, kind, n) {
    return h_flex()
      .id(`gh-open-${kind}-${n}`)
      .h(24)
      .px(6)
      .rounded(5)
      .flex_none()
      .items_center()
      .hover((el) => el.bg(t.raised))
      .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
      .on_click((_e, cx) => this.web(kind, n, cx))
      .child(div().text_size(11).text_color(t.muted).child("↗"));
  }

  prRow(t, pr) {
    const badge = pr.isDraft
      ? ["draft", t.dim]
      : pr.reviewDecision === "APPROVED"
        ? ["approved", t.done]
        : pr.reviewDecision === "CHANGES_REQUESTED"
          ? ["changes", t.blocked]
          : pr.reviewDecision === "REVIEW_REQUIRED"
            ? ["review", t.working]
            : null;
    return h_flex()
      .id(`gh-pr-${pr.number}`)
      .h(46)
      .mx(6)
      .px(9)
      .gap(8)
      .rounded(6)
      .items_center()
      .hover((el) => el.bg(t.hover))
      .on_click((_e, cx) => this.open("pr", pr.number))
      .child(div().w(38).flex_none().text_size(10.5).text_color(t.dim).child(`#${pr.number}`))
      .child(v_flex()
        .flex_1()
        .gap(1)
        .child(div().truncate().text_color(t.foreground).child(pr.title))
        .child(h_flex()
          .gap(6)
          .text_size(10.5)
          .items_center()
          .child(div().text_color(t.muted).child(pr.author?.login ?? ""))
          .child(div().text_color(t.dim).child("·"))
          .child(div().text_color(t.dim).child(rel(pr.updatedAt)))
          .when(!!badge, (el) => el.child(div().text_color(badge[1]).child(badge[0])))))
      .child(this.openButton(t, "pr", pr.number));
  }

  issueRow(t, issue) {
    const labels = (issue.labels ?? []).slice(0, 2);
    return h_flex()
      .id(`gh-issue-${issue.number}`)
      .h(46)
      .mx(6)
      .px(9)
      .gap(8)
      .rounded(6)
      .items_center()
      .hover((el) => el.bg(t.hover))
      .on_click((_e, cx) => this.open("issue", issue.number))
      .child(div().w(38).flex_none().text_size(10.5).text_color(t.dim).child(`#${issue.number}`))
      .child(v_flex()
        .flex_1()
        .gap(1)
        .child(div().truncate().text_color(t.foreground).child(issue.title))
        .child(h_flex()
          .gap(5)
          .text_size(10.5)
          .items_center()
          .child(div().text_color(t.muted).child(issue.author?.login ?? ""))
          .child(div().text_color(t.dim).child("·"))
          .child(div().text_color(t.dim).child(rel(issue.updatedAt)))
          .children(labels.map((l) => h_flex()
            .gap(3)
            .items_center()
            .child(div().w(6).h(6).rounded(3).flex_none().bg(`#${(l.color ?? "888888").slice(0, 6)}`))
            .child(div().text_color(t.dim).child(l.name))))))
      .child(this.openButton(t, "issue", issue.number));
  }

  rows(t) {
    if (this.error) return this.message(t, this.error);
    if (this.said) return this.message(t, this.said);
    const list = (this.tab === "prs" ? this.prs : this.issues) ?? [];
    const q = this.filter.trim().toLowerCase();
    const shown = q ? list.filter((x) => x.title.toLowerCase().includes(q) || String(x.number).includes(q)) : list;
    if (this.loading && !list.length) return this.message(t, "Loading…");
    if (!shown.length) {
      return this.message(t, q ? "Nothing matches." : this.tab === "prs" ? "No open pull requests." : "No open issues.");
    }
    return v_flex()
      .flex_1()
      .w_full()
      .overflow_y_scrollbar()
      .py(2)
      .children(shown.map((x) => (this.tab === "prs" ? this.prRow(t, x) : this.issueRow(t, x))));
  }

  render(_cx) {
    const t = theme();
    return v_flex()
      .size_full()
      .bg(t.chrome)
      .text_size(12.5)
      .child(this.header(t))
      .child(this.tabs(t))
      .child(this.search(t))
      .child(this.rows(t));
  }
}
