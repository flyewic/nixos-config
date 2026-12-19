// Spotlight: fuzzy-jump to spaces, tabs, panes/splits, agents and terminal text.
// Opened by mod.open:spotlight. ↑/↓ move, Enter goes, Esc closes.
import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex, InputState, Input } from "gpui-base";
import { spaces, panes, terminals, theme, run, hc, closeOverlay, props } from "herdr";

const MAX_ROWS = 9;
const MAX_RESULTS = 60;
const CONTENT_TERMINALS = 24;
const CONTENT_LINES = 80;
const PREVIEW_LINES = 40;

const clean = (s) =>
  (s ?? "")
    .replace(/\x1b\[[0-9;?]*[ -/]*[@-~]/g, "")
    .replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, "");

const base = (p) => (p ?? "").split(/[\\/]/).filter(Boolean).pop() ?? p ?? "";
const lower = (s) => (s ?? "").toLowerCase();

// Subsequence score: earlier, consecutive and word-start matches score higher.
function fuzzy(q, text) {
  if (!q) return 0;
  const s = lower(text);
  let i = 0;
  let last = -2;
  let streak = 0;
  let score = 0;
  for (const ch of q) {
    const at = s.indexOf(ch, i);
    if (at < 0) return -1;
    score += 12;
    if (at === last + 1) {
      streak++;
      score += 8 + streak * 7;
    } else streak = 0;
    if (at === 0) score += 35;
    else if (/[\/_.\-\s:]/.test(s[at - 1])) score += 18;
    last = at;
    i = at + 1;
  }
  if (s.startsWith(q)) score += 45;
  else if (s.includes(q)) score += 25;
  return score - Math.min(18, s.length / 8);
}

function mruBoost(at) {
  if (!at) return 0;
  const age = (Date.now() - at) / 60000;
  if (age < 2) return 70;
  if (age < 10) return 45;
  if (age < 60) return 20;
  return 5;
}

function statusBoost(status) {
  if (status === "blocked") return 45;
  if (status === "done") return 25;
  if (status === "working") return 8;
  return 0;
}

export default class Spotlight extends View {
  init(_props, cx) {
    this.filter = "";
    this.input = InputState.new({ placeholder: "Spaces, tabs, splits, agents, terminal text…" });
    this.input.on("change", (_e, cx) => {
      this.filter = this.input.value();
      this.at = 0;
      this.indexSoon(cx);
      this.previewSoon(cx, 40);
      // Coalesce fast typing into one window redraw; the input paints itself.
      if (this.filterTimer) this.filterTimer.cancel();
      this.filterTimer = cx.timer.after(30, (cx) => cx.notify());
    });
    this.input.on("submit", () => this.pick());
    this.input.focus();
    // The overlay mounts a frame or two after it opens; focus early and once more.
    cx.timer.after(80, () => this.input.focus());
    cx.timer.after(250, () => this.input.focus());
    this.at = 0;
    this.content = {};
    this.handle = cx.focus_handle();
    this.mru = JSON.parse(localStorage.getItem("spotlight.mru") ?? "{}");
    this.pendingPreview = new Set();
    this.failed = new Set();
    this.indexing = false;
    this.indexedAt = 0;
    this.indexTimer = null;
    this.previewTimer = null;
    this.filterTimer = null;
    this.previewSoon(cx, 250);
    // One-shot fallbacks for a first frame that raced the live data; never a timer that ticks forever.
    cx.timer.after(400, (cx) => this.ensurePreview(cx));
    cx.timer.after(1200, (cx) => this.ensurePreview(cx));
  }

  close() {
    closeOverlay(props().overlay);
  }

  // Read one terminal's tail. Shared by the preview and the content index so a
  // terminal is never read twice, and never read just because the overlay opened.
  readTerminal(address, cx) {
    if (this.content[address] || this.pendingPreview.has(address) || this.failed.has(address)) return;
    this.pendingPreview.add(address);
    cx.spawn(async (cx) => {
      try {
        const r = await hc(["read", address, "--lines", String(PREVIEW_LINES)]);
        if (r.code === 0) this.content[address] = r.stdout;
        else this.failed.add(address);
      } catch {
        this.failed.add(address);
      } finally {
        this.pendingPreview.delete(address);
        try { cx.notify(); } catch {}
      }
    });
  }

  // Index terminal text only when someone is actually searching for it.
  indexSoon(cx) {
    if (this.filter.trim().length < 2) return;
    if (Date.now() - this.indexedAt < 15000) return;
    if (this.indexTimer) this.indexTimer.cancel();
    this.indexTimer = cx.timer.after(180, (cx) => this.indexContent(cx));
  }

  indexContent(cx) {
    if (this.indexing) return;
    const list = terminals()
      .filter((t) => t.state === "live" && !this.content[t.address] && !this.pendingPreview.has(t.address) && !this.failed.has(t.address))
      .slice(0, CONTENT_TERMINALS);
    if (!list.length) {
      this.indexedAt = Date.now();
      return;
    }
    this.indexing = true;
    cx.spawn(async (cx) => {
      // One notify for the batch: a notify per terminal redraws the whole window each time.
      for (const t of list) {
        try {
          const r = await hc(["read", t.address, "--lines", String(CONTENT_LINES)]);
          if (r.code === 0) this.content[t.address] = r.stdout;
          else this.failed.add(t.address);
        } catch {
          this.failed.add(t.address);
        }
      }
      this.indexing = false;
      this.indexedAt = Date.now();
      try { cx.notify(); } catch {}
    });
  }

  // The preview needs only the selected terminal; debounce arrow keys so a held
  // key does not spawn a read per row.
  previewSoon(cx, delay = 80) {
    if (this.previewTimer) this.previewTimer.cancel();
    this.previewTimer = cx.timer.after(delay, (cx) => this.ensurePreview(cx));
  }

  ensurePreview(cx) {
    const { sel } = this.currentRows();
    const address = sel?.previewTerminal ?? sel?.terminal;
    if (address) this.readTerminal(address, cx);
  }

  rows() {
    const f = lower(this.filter.trim());
    const all = spaces();
    const allPanes = panes();
    const allTerms = terminals();
    const tByAddr = new Map(allTerms.map((t) => [t.address, t]));
    const pByAddr = new Map(allPanes.filter((p) => p.terminal).map((p) => [p.terminal, p]));
    const tabAt = new Map();
    for (const s of all) for (const tab of s.tabs) tabAt.set(tab.id, { s, tab });

    const out = [];
    for (const s of all) {
      const leadTab = s.tabs.find((tab) => tab.active) ?? s.tabs[0];
      const leadPane = leadTab && allPanes.find((p) => p.tab === leadTab.id && p.terminal);
      out.push({
        kind: "space",
        key: `space:${s.id}`,
        title: s.name,
        sub: [base(s.folder) || s.folder, s.machine, `${s.tabs.length} tab${s.tabs.length === 1 ? "" : "s"}`]
          .filter(Boolean)
          .join(" · "),
        hay: [s.name, s.folder, s.machine].filter(Boolean).join(" "),
        status: s.status,
        space: s.id,
        active: s.active,
        previewTerminal: leadPane?.terminal,
      });
    }
    for (const [id, { s, tab }] of tabAt) {
      const lead =
        allPanes.find((p) => p.tab === id && p.terminal && p.program?.agent) ??
        allPanes.find((p) => p.tab === id && p.terminal);
      const app = allPanes
        .filter((p) => p.tab === id)
        .map((p) => p.program?.name)
        .filter(Boolean)
        .join(" ");
      out.push({
        kind: "tab",
        key: `tab:${id}`,
        title: tab.name,
        sub: [s.name, lead?.branch, lead?.cwd ? base(lead.cwd) : null].filter(Boolean).join(" · "),
        hay: [tab.name, s.name, tab.index, lead?.cwd, lead?.branch, app].filter(Boolean).join(" "),
        status: tab.status,
        space: s.id,
        tab: id,
        active: tab.active,
        previewTerminal: lead?.terminal,
      });
    }
    for (const p of allPanes) {
      const where = tabAt.get(p.tab);
      const t = p.terminal ? tByAddr.get(p.terminal) : null;
      const kind = p.mod ? "mod" : where?.tab.panes > 1 ? "split" : "pane";
      out.push({
        kind,
        key: `pane:${p.pane}`,
        title: p.title || p.program?.name || p.mod || p.pane,
        sub: [where?.s.name, where?.tab.name, p.branch, p.cwd ? base(p.cwd) : null]
          .filter(Boolean)
          .join(" · "),
        hay: [p.title, p.cwd, p.branch, p.program?.name, p.mod, t?.agent].filter(Boolean).join(" "),
        status: p.status,
        space: where?.s.id,
        tab: p.tab,
        pane: p.pane,
        terminal: p.terminal,
        focused: p.focused,
      });
    }
    for (const t of allTerms) {
      if (t.state !== "live" || pByAddr.has(t.address)) continue;
      out.push({
        kind: "worker",
        key: `term:${t.address}`,
        title: t.name || t.agent || t.address,
        sub: [t.where, t.cwd ? base(t.cwd) : null].filter(Boolean).join(" · "),
        hay: [t.name, t.agent, t.cwd, t.where, t.address].filter(Boolean).join(" "),
        status: t.status,
        terminal: t.address,
        hasAgent: Boolean(t.agent),
      });
    }

    if (f.length >= 2) {
      const hits = [];
      for (const [addr, text] of Object.entries(this.content)) {
        const lines = text.split("\n");
        let best = null;
        let bestScore = 0;
        for (let i = 0; i < lines.length; i++) {
          const line = clean(lines[i]).trim();
          if (line.length < 2) continue;
          const score = fuzzy(f, line);
          if (score > bestScore) {
            bestScore = score;
            best = { line, i };
          }
        }
        if (!best) continue;
        const t = tByAddr.get(addr);
        const p = pByAddr.get(addr);
        const where = p ? tabAt.get(p.tab) : null;
        const shownLine = best.line.replace(/^[\s\u2500-\u257f]+|[\s\u2500-\u257f]+$/g, "") || best.line;
        hits.push({
          kind: "content",
          key: p ? `pane:${p.pane}` : `term:${addr}`,
          id: `content:${addr}`,
          title: shownLine,
          sub: [t?.name || t?.agent || addr, where?.s.name, where?.tab.name].filter(Boolean).join(" · "),
          hay: best.line,
          status: t?.status,
          terminal: addr,
          hasAgent: Boolean(t?.agent),
          space: where?.s.id,
          tab: p?.tab,
          pane: p?.pane,
          line: best.i,
          score: bestScore,
        });
      }
      hits.sort((a, b) => b.score - a.score);
      out.push(...hits.slice(0, 6));
    }

    const scored = [];
    for (const item of out) {
      let score = 0;
      if (f) {
        const title = fuzzy(f, item.title);
        const extra = fuzzy(f, item.hay ?? "");
        if (title < 0 && extra < 0) continue;
        score = Math.max(title, 0) * 2 + Math.max(extra, 0);
      }
      score += mruBoost(this.mru[item.key]);
      score += statusBoost(item.status);
      if (item.active) score += 18;
      if (item.focused) score += 6;
      if (item.kind === "content") score += 10;
      scored.push({ ...item, score });
    }
    scored.sort((a, b) => b.score - a.score || String(a.title).localeCompare(String(b.title)));
    return scored.slice(0, MAX_RESULTS);
  }

  currentRows() {
    const rows = this.rows();
    if (!rows.length) return { rows, at: 0, sel: undefined };
    const at = Math.max(0, Math.min(this.at ?? 0, rows.length - 1));
    return { rows, at, sel: rows[at] };
  }

  pick() {
    const { sel } = this.currentRows();
    this.go(sel);
  }

  go(item) {
    if (!item) return;
    this.mru[item.key] = Date.now();
    localStorage.setItem("spotlight.mru", JSON.stringify(this.mru));
    this.close();
    if (item.kind === "space") {
      run("space.select", { id: item.space });
    } else if (item.kind === "tab") {
      if (item.space) run("space.select", { id: item.space });
      run("tab.select", { id: item.tab });
    } else if (item.pane) {
      if (item.space) run("space.select", { id: item.space });
      if (item.tab) run("tab.select", { id: item.tab });
      run("pane.focus", { pane: item.pane });
    } else if (item.terminal) {
      if (item.hasAgent) run("agent.focus", { terminal: item.terminal });
      else run("terminal.peek", { terminal: item.terminal });
    }
  }

  glyph(t, status) {
    // Static status marks: a spinning svg makes the whole window redraw continuously.
    const mark = status === "working" ? "◐" : status === "blocked" ? "◉" : status === "done" ? "●" : status === "idle" ? "✓" : "·";
    return div().w(12).flex_none().text_size(11).text_color(status ? t[status] ?? t.dim : t.dim).child(mark);
  }

  previewLines(item) {
    const address = item?.previewTerminal ?? item?.terminal;
    const raw = address ? this.content[address] : null;
    if (!raw) return [];
    const lines = raw.split("\n");
    if (item.kind === "content" && item.line !== undefined) {
      const from = Math.max(0, item.line - 4);
      return lines.slice(from, item.line + 6).map(clean);
    }
    const trimmed = lines.filter((line) => clean(line).trim()).slice(-16);
    return trimmed.map(clean);
  }

  search(t) {
    return h_flex()
      .h(36)
      .flex_none()
      .px(10)
      .gap(8)
      .items_center()
      .rounded(9)
      .border_1()
      .border_color(t.accent)
      .bg(t.background)
      .child(svg("mods/workspace-chrome/search.svg").size(15).flex_none().text_color(t.dim))
      .child(Input.new(this.input).flex_1().h_full().text_size(12.8).text_color(t.foreground));
  }

  row(t, item, on) {
    return h_flex()
      .id(item.id ?? item.key)
      .h(34)
      .px(9)
      .gap(9)
      .rounded(7)
      .items_center()
      .cursor_pointer()
      .when(on, (el) => el.bg(t.hover))
      .hover((el) => el.bg(t.hover))
      .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
      .on_click(() => this.go(item))
      .child(this.glyph(t, item.status))
      .child(v_flex()
        .flex_1()
        .min_w(0)
        .gap(0)
        .child(div().truncate().text_size(12.5).when(on, (el) => el.font_semibold()).text_color(t.foreground).child(item.title))
        .child(div().truncate().text_size(10.5).text_color(t.dim).child(item.sub ?? "")))
      .child(div().text_size(9.5).flex_none().text_color(t.dim).child(item.kind));
  }

  preview(t, item) {
    const lines = this.previewLines(item);
    return v_flex()
      .w(310)
      .flex_none()
      .h_full()
      .min_h(0)
      .pl(12)
      .gap(6)
      .border_l(1)
      .border_color(t.border)
      .child(div().truncate().text_size(11.5).font_semibold().text_color(t.foreground).child(item?.title ?? "Nothing matches."))
      .child(div().truncate().text_size(10).text_color(t.dim).child(item?.sub ?? ""))
      .when(lines.length > 0, (el) =>
        el.child(
          v_flex()
            .flex_1()
            .min_h(0)
            .overflow_y_scrollbar()
            .gap(0)
            .children(lines.map((line) => div().truncate().font_family("JetBrains Mono").text_size(10).text_color(t.muted).child(line || " "))),
        ),
      )
      .when(lines.length === 0 && (item?.previewTerminal ?? item?.terminal), (el) =>
        el.child(div().text_size(10).text_color(t.dim).child("reading…")),
      )
      .when(lines.length === 0 && !(item?.previewTerminal ?? item?.terminal) && item, (el) =>
        el.child(v_flex().gap(3).text_size(10).text_color(t.dim).child("Enter to go.")),
      );
  }

  footer(t, count) {
    return h_flex()
      .flex_none()
      .gap(10)
      .text_size(10.5)
      .text_color(t.dim)
      .child("Esc close")
      .child("·")
      .child("↑↓ move")
      .child("·")
      .child("Enter go")
      .child("·")
      .child(`${count ? (this.at ?? 0) + 1 : 0}/${count}`);
  }

  render(_cx) {
    const t = theme();
    const { rows, at, sel } = this.currentRows();
    this.at = at;
    const start = Math.max(0, Math.min(at - 4, rows.length - MAX_ROWS));
    const shown = rows.slice(start, start + MAX_ROWS);
    return v_flex()
      .id("spotlight")
      .track_focus(this.handle)
      .size_full()
      .min_h(0)
      .p(14)
      .gap(10)
      .rounded(10)
      .border(1)
      .border_color(t.border)
      .bg(t.popover)
      .text_color(t.foreground)
      .on_key_down((e, cx) => {
        const k = e.key;
        if (k === "escape") return this.close();
        if (k === "down" || (e.modifiers.control && k === "n")) this.at = Math.min(rows.length - 1, at + 1);
        else if (k === "up" || (e.modifiers.control && k === "p")) this.at = Math.max(0, at - 1);
        else if (k === "pagedown") this.at = Math.min(rows.length - 1, at + MAX_ROWS);
        else if (k === "pageup") this.at = Math.max(0, at - MAX_ROWS);
        else return;
        this.previewSoon(cx, 50);
        cx.stop_propagation();
        cx.notify();
      })
      .child(this.search(t))
      .child(
        h_flex()
          .flex_1()
          .min_h(0)
          .gap(12)
          .child(v_flex().flex_1().min_w(0).min_h(0).gap(1).children(shown.map((item) => this.row(t, item, item === sel))))
          .child(this.preview(t, sel)),
      )
      .child(this.footer(t, rows.length));
  }
}
