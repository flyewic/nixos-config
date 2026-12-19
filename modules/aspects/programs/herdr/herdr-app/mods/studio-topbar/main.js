// Studio Top Bar: unified tab strip with settled-tabs pill, space indicator,
// Spotlight, Scratchpad, fluid Tools menu, Look tweaker, and properly placed
// window controls at the far right edge.
import { View, div, svg, image } from "gpui-kit";
import { h_flex, ScrollHandle } from "gpui-base";
import {
  spaces,
  panes,
  agents,
  terminals,
  run,
  hc,
  openOverlay,
  closeOverlay,
  theme,
  window,
  shared,
  setShared,
  layout,
  settings,
  nextCommand,
  setWindowTitle,
  checking,
} from "herdr";

function find(node, id) {
  if (node?.id === id) return node;
  for (const child of node?.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

const clean = (s) => (s ?? "").replace(/^[^\p{L}\p{N}\p{Ps}\p{Pi}]+/u, "").replace(/^\[ [!.] \] /, "").trim();

function tabLabel(tab, lead) {
  const prog = lead?.program?.name;
  const base = tab.named ? tab.name : prog ?? "Terminal";
  if (!lead?.program?.agent) return base;
  const live = clean(lead.title);
  const path = /^[~/]|^[A-Za-z]:\\/.test((lead.title ?? "").replace(/^[^\p{L}\p{N}~/]+/u, ""));
  let chosen =
    live &&
    live !== lead.terminal &&
    live !== prog &&
    !path &&
    !live.includes("@") &&
    live.toLowerCase() !== lead.program.key
      ? live
      : "";
  if (!chosen && lead.terminal) {
    const term = terminals().find((t) => t.address === lead.terminal);
    const extra =
      term?.report?.title ||
      ((lead.app === "antigravity" || lead.program?.key === "antigravity") ? term?.labels?.["agy.title"] : "");
    const cleaned = clean(extra);
    if (cleaned && cleaned !== prog && cleaned.toLowerCase() !== lead.program.key) chosen = cleaned;
  }
  return (tab.name === prog || !tab.named) && chosen ? chosen : base;
}

async function getScratchTerminal() {
  const list = terminals();
  let term = list.find((t) => t.name === "scratch" && t.state === "live");
  if (term?.address) return term.address;
  try {
    const res = await hc([
      "run",
      "--json",
      "--name",
      "scratch",
      "--bg",
      "--no-parent",
      "--outlive-parent",
      "env",
      "TERM=xterm-256color",
      "fish",
    ]);
    if (res.stdout) {
      try {
        const parsed = JSON.parse(res.stdout);
        if (parsed.address) return parsed.address;
      } catch {}
    }
  } catch {}
  const refreshed = terminals();
  term = refreshed.find((t) => t.name === "scratch" && t.state === "live");
  return term?.address || "scratch";
}

export async function toggleScratchOverlay() {
  const active = shared("scratch.overlay");
  if (active) {
    closeOverlay(active);
    setShared("scratch.overlay", null);
    return;
  }
  const addr = await getScratchTerminal();
  const id = openOverlay({
    kind: "window",
    key: "studio-scratchpad",
    width: 980,
    height: 600,
    layout: {
      type: "column",
      children: [
        {
          id: "scratch-header",
          type: "block",
          size: { px: 34 },
          content: { mod: "scratch", props: { role: "titlebar", terminal: addr } },
        },
        {
          id: "scratch-term",
          type: "block",
          content: { terminal: addr },
        },
      ],
    },
  });
  setShared("scratch.overlay", id);
}

export function openFloatingTool(modName, title, width = 520, height = 620) {
  openOverlay({
    kind: "window",
    key: `studio-float-${modName}`,
    width,
    height,
    layout: {
      type: "column",
      children: [
        {
          id: `float-hdr-${modName}`,
          type: "block",
          size: { px: 34 },
          content: { mod: "studio-menus", props: { mode: "float-header", modName, title } },
        },
        {
          id: `float-body-${modName}`,
          type: "block",
          content: { mod: modName },
        },
      ],
    },
  });
}

export default class StudioTopbar extends View {
  init(_props, cx) {
    this.pressed = null;
    this.scroll = ScrollHandle.new();
    this.swipe = { acc: 0, steps: 0, at: 0, last: 0 };
    this.lastTitle = null;
    try {
      this.panels = JSON.parse(localStorage.getItem("studio.panels") ?? "{}");
    } catch {
      this.panels = {};
    }
    if (!this.panels || typeof this.panels !== "object" || Array.isArray(this.panels)) this.panels = {};
    if (checking()) return;

    cx.spawn(async (cx) => {
      for (;;) {
        try {
          const cmd = await nextCommand();
          if (cmd === "scratch") await toggleScratchOverlay();
          else if (cmd === "tools") openOverlay({ mod: "studio-menus", kind: "popup", width: 290, height: 390, props: { mode: "tools" } });
          else if (cmd === "look") openOverlay({ mod: "studio-menus", kind: "popup", width: 340, height: 480, props: { mode: "look" } });
          else if (cmd === "usage") openOverlay({ mod: "provider-usage", kind: "popup", width: 350, height: 500, props: { mode: "popover" } });
          else if (cmd === "notes") openFloatingTool("notes", "Notes", 540, 620);
          else if (cmd === "github") openFloatingTool("gh", "GitHub", 560, 640);
          else if (cmd === "fleet") openFloatingTool("fleet", "Fleet Monitor", 520, 560);
          cx.notify();
        } catch {
          break;
        }
      }
    });
  }

  wheel(e) {
    if (e.delta_lines) {
      if (e.delta_lines.y) run(e.delta_lines.y > 0 ? "tab.prev" : "tab.next");
      return;
    }
    const s = this.swipe;
    const now = Date.now();
    if (e.touch_phase === "started" || now - s.at > 250 || e.delta.y * s.acc < 0) {
      Object.assign(s, { acc: 0, steps: 0 });
    }
    s.at = now;
    s.acc += e.delta.y;
    const need = s.steps ? 60 : 20;
    if (Math.abs(s.acc) < need || now - s.last < 100) return;
    s.acc -= Math.sign(s.acc) * need;
    s.steps++;
    s.last = now;
    run(e.delta.y > 0 ? "tab.prev" : "tab.next");
  }

  syncPanel(space, panel, body) {
    if (!space || !panel) return;
    const now = panel.hidden ? null : body?.active ?? null;
    if (space.id !== this.space) {
      const first = this.space === undefined;
      this.space = space.id;
      this.pending = null;
      if (!(first && !(space.id in this.panels))) {
        const want = this.panels[space.id] ?? null;
        if (want !== now) {
          this.pending = { want, until: Date.now() + 1000 };
          if (want) {
            run("layout.select", { stack: "panel-body", child: want });
            run("layout.show", { id: "panel" });
          } else {
            run("layout.hide", { id: "panel" });
          }
          return;
        }
      }
    }
    if (this.pending) {
      if (this.pending.want !== now && Date.now() < this.pending.until) return;
      this.pending = null;
    }
    if (this.panels[space.id] === now) return;
    this.panels[space.id] = now;
    localStorage.setItem("studio.panels", JSON.stringify(this.panels));
  }

  updateWindowTitle(space, activeTab) {
    const blocked = agents().filter((a) => a.status === "blocked").length;
    const parts = [];
    if (blocked > 0) parts.push(`(${blocked}!)`);
    if (space?.name) parts.push(space.name);
    if (activeTab) {
      const lead = panes().find((p) => p.tab === activeTab.id && p.program?.agent) ?? panes().find((p) => p.tab === activeTab.id);
      parts.push(tabLabel(activeTab, lead));
    }
    const next = parts.length ? `${parts.join(" · ")} — Herdr` : "Herdr";
    if (next !== this.lastTitle) {
      this.lastTitle = next;
      setWindowTitle(next);
    }
  }

  render() {
    const t = theme();
    const root = layout();
    const sidebar = find(root, "sidebar");
    const panel = find(root, "panel");
    const body = find(root, "panel-body");
    const w = window();

    const space = spaces().find((p) => p.active);
    const allTabs = space?.tabs ?? [];
    const shown = allTabs.filter((tab) => !tab.settled || tab.active);
    const settled = allTabs.filter((tab) => tab.settled && !tab.active);
    const active = shown.findIndex((tab) => tab.active);
    const selected = shown[active]?.id;

    if (selected !== this.selected || active !== this.selectedIndex) {
      this.selected = selected;
      this.selectedIndex = active;
      if (active >= 0) this.scroll.scroll_to_item(active);
    }

    this.syncPanel(space, panel, body);
    if (!checking()) this.updateWindowTitle(space, shown[active]);

    const stop = (_e, cx) => cx.stop_propagation();
    const spaceColors = shared("space.colors") ?? {};
    const spaceColorKey = space ? spaceColors[space.id] : null;
    const spaceDotColor = (spaceColorKey && t[spaceColorKey]) || t.accent;
    const panelOpen = Boolean(panel && !panel.hidden);
    const scratchOpen = Boolean(shared("scratch.overlay"));

    const lightsPadding =
      w?.platform === "macos" && w.titlebar === "none" && !w.fullscreen && root?.traffic_lights
        ? Math.max(10, (root.traffic_lights[0] + 64) / (settings().zoom || 1) - (sidebar?.hidden ? 0 : sidebar?.size?.px ?? 0))
        : 10;

    const iconBtn = (id, content, tip, action, activeState = false) =>
      div()
        .id(id)
        .h(26)
        .min_w(26)
        .px(5)
        .flex_none()
        .flex()
        .items_center()
        .justify_center()
        .rounded(6)
        .cursor_pointer()
        .bg(activeState ? t.selected : t.chrome)
        .text_color(activeState ? t.foreground : t.muted)
        .hover((s) => s.bg(t.hover).text_color(t.foreground))
        .tooltip(tip)
        .on_mouse_down("left", stop)
        .on_click(action)
        .child(content);

    const pillBtn = (id, icon, text, hint, tip, action, activeState = false) =>
      h_flex()
        .id(id)
        .h(26)
        .px(8)
        .gap(5)
        .flex_none()
        .items_center()
        .rounded(6)
        .cursor_pointer()
        .border(1)
        .border_color(activeState ? t.input : t.chrome)
        .bg(activeState ? t.raised : t.chrome)
        .text_size(11.8)
        .text_color(activeState ? t.foreground : t.muted)
        .hover((s) => s.bg(t.hover).text_color(t.foreground))
        .tooltip(tip)
        .on_mouse_down("left", stop)
        .on_click(action)
        .when(Boolean(icon), (el) => el.child(svg(icon).size(13).flex_none()))
        .child(div().child(text))
        .when(Boolean(hint), (el) => el.child(div().text_size(10).text_color(t.dim).child(hint)));

    const renderTab = (c, i) => {
      const lead = panes().find((p) => p.tab === c.id && p.program?.agent) ?? panes().find((p) => p.tab === c.id);
      const program = lead?.program;
      const name = tabLabel(c, lead);
      return h_flex()
        .id(`tab-${c.id}`)
        .h(28)
        .px(9)
        .gap(6)
        .rounded(7)
        .items_center()
        .flex_none()
        .cursor_pointer()
        .text_size(12.2)
        .when(i <= active, (el) =>
          el.on_size_change((_size, cx) => {
            this.scroll.scroll_to_item(active);
            cx.notify();
          })
        )
        .border(1)
        .border_color(c.active ? t.border : t.chrome)
        .bg(c.active ? t.raised : t.chrome)
        .text_color(c.active ? t.foreground : t.muted)
        .hover((s) => s.bg(t.hover).text_color(t.foreground))
        .on_mouse_down("left", (e, cx) => {
          cx.stop_propagation();
          this.pressed = i;
          if (e.click_count === 2) run("tab.rename", { id: c.id });
        })
        .on_mouse_up("left", () => {
          const from = this.pressed;
          this.pressed = null;
          if (from !== null && from !== i) {
            run("tab.move", { id: shown[from].id, index: allTabs.findIndex((x) => x.id === c.id) + 1 });
          } else {
            run("tab.select", { id: c.id });
          }
        })
        .on_mouse_down("middle", (_e, cx) => {
          cx.stop_propagation();
          if (allTabs.length > 1) run("tab.settle", { id: c.id });
        })
        .on_mouse_down("right", (_e, cx) => {
          cx.stop_propagation();
          openOverlay({ mod: "menu", kind: "popup", width: 200, props: { tab: "tab", target: { id: c.id, space: space.id } } });
        })
        .when(Boolean(program?.icon), (el) =>
          el.child(program.tint ? svg(program.icon).size(13).text_color(c.active ? t.foreground : t.muted) : image(program.icon).size(13))
        )
        .child(div().max_w(165).truncate().child(c.zoomed ? `${name} · Z` : name))
        .when(c.status === "working", (el) =>
          el.child(svg("mods/workspace-chrome/spinner.svg").size(11).flex_none().text_color(t.working).spin(900))
        )
        .when(c.status === "blocked" || c.status === "done", (el) =>
          el.child(div().size(6).rounded_full().bg(t[c.status]))
        )
        .when(c.active && shown.length > 1, (el) =>
          el.child(
            div()
              .id(`settle-${c.id}`)
              .size(16)
              .flex()
              .items_center()
              .justify_center()
              .rounded(4)
              .text_color(t.dim)
              .hover((s) => s.bg(t.selected).text_color(t.foreground))
              .tooltip("Settle tab (hide while running · middle-click)")
              .on_mouse_down("left", stop)
              .on_click((_e, cx) => {
                cx.stop_propagation();
                run("tab.settle", { id: c.id });
              })
              .child(svg("mods/workspace-chrome/archive.svg").size(11))
          )
        )
        .when(c.active, (el) =>
          el.child(
            div()
              .id(`close-${c.id}`)
              .size(16)
              .flex()
              .items_center()
              .justify_center()
              .rounded(4)
              .text_color(t.dim)
              .hover((s) => s.bg(t.selected).text_color(t.foreground))
              .tooltip("Close tab")
              .on_mouse_down("left", stop)
              .on_click((_e, cx) => {
                cx.stop_propagation();
                run("tab.close", { id: c.id });
              })
              .child(svg("mods/pane/close.svg").size(11))
          )
        );
    };

    const settledBlocked = settled.some((s) => s.status === "blocked");
    const settledDone = settled.some((s) => s.status === "done");

    return h_flex()
      .size_full()
      .min_w(0)
      .px(8)
      .pl(lightsPadding)
      .gap(4)
      .items_center()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .on_mouse_up("left", () => {
        this.pressed = null;
      })
      .on_scroll_wheel((e) => this.wheel(e))
      // Show sidebar reveal button when sidebar is completely hidden
      .when(Boolean(sidebar?.hidden), (el) =>
        el.child(
          iconBtn("reveal-sidebar", svg("mods/workspace-chrome/panel-left.svg").size(14), "Show sidebar (Ctrl+Shift+B)", () =>
            run("layout.show", { id: "sidebar" })
          )
        )
      )
      // Subtle active space context chip when sidebar is hidden or narrow
      .when(Boolean(space) && (Boolean(sidebar?.hidden) || (sidebar?.size?.px ?? 240) < 160), (el) =>
        el.child(
          h_flex()
            .id("space-chip")
            .h(26)
            .px(8)
            .gap(6)
            .flex_none()
            .items_center()
            .rounded(6)
            .bg(t.surface)
            .border(1)
            .border_color(t.border)
            .cursor_pointer()
            .hover((s) => s.bg(t.hover))
            .tooltip("Switch space (Ctrl+Shift+K)")
            .on_mouse_down("left", stop)
            .on_click(() => run("mod.open", { name: "picker" }))
            .child(div().size(6).rounded_full().bg(spaceDotColor))
            .child(div().max_w(110).truncate().text_size(11.8).font_medium().text_color(t.foreground).child(space.name))
            .when(Boolean(space.branch), (b) =>
              b.child(div().max_w(80).truncate().text_size(10.5).text_color(t.dim).child(space.branch))
            )
        )
      )
      // Scrollable tab strip
      .child(
        h_flex()
          .id("studio-tab-scroll")
          .flex_1()
          .min_w(0)
          .h_full()
          .items_center()
          .gap(4)
          .overflow_x_scrollbar()
          .track_scroll(this.scroll)
          .on_size_change((_size, cx) => {
            if (active >= 0) {
              this.scroll.scroll_to_item(active);
              cx.notify();
            }
          })
          .children(shown.map(renderTab))
          .child(
            iconBtn(
              "tab-new",
              svg("mods/workspace-chrome/plus.svg").size(14),
              "New tab or agent (Ctrl+Shift+T)",
              () => openOverlay({ mod: "new-menu", kind: "popup", width: 250, height: 512 })
            )
          )
          .when(settled.length > 0, (el) =>
            el.child(
              h_flex()
                .id("settled-tabs-pill")
                .h(24)
                .px(7)
                .gap(5)
                .flex_none()
                .items_center()
                .rounded(6)
                .cursor_pointer()
                .bg(t.surface)
                .border(1)
                .border_color(settledBlocked ? t.blocked : t.border)
                .text_size(11)
                .text_color(t.muted)
                .hover((s) => s.bg(t.hover).text_color(t.foreground))
                .tooltip("Settled tabs — still running in background")
                .on_mouse_down("left", stop)
                .on_click(() =>
                  openOverlay({ mod: "studio-menus", kind: "popup", width: 280, height: 300, props: { mode: "settled" } })
                )
                .child(svg("mods/workspace-chrome/archive.svg").size(11).text_color(settledBlocked ? t.blocked : settledDone ? t.done : t.dim))
                .child(`${settled.length} settled`)
            )
          )
      )
      // Right utilities (cleanly BEFORE window controls!)
      .child(
        pillBtn(
          "topbar-bar",
          "mods/workspace-chrome/search.svg",
          "Jump",
          w?.platform === "macos" ? "⌘K" : "^K",
          "Bar quick switcher (Ctrl+K)",
          () => run("mod.open", { name: "bar" })
        )
      )
      .child(
        pillBtn(
          "topbar-scratch",
          "icons/shell.svg",
          "Scratch",
          null,
          "Floating scratchpad terminal (Alt+F)",
          () => toggleScratchOverlay(),
          scratchOpen
        )
      )
      .child(
        pillBtn(
          "topbar-tools",
          "mods/workspace-chrome/layers.svg",
          "Tools",
          "▾",
          "Fluid tools menu (float or dock Files, Changes, GitHub, Notes, Fleet, Usage)",
          () => openOverlay({ mod: "studio-menus", kind: "popup", width: 300, height: 420, props: { mode: "tools" } })
        )
      )
      .child(
        iconBtn(
          "topbar-inspector",
          svg("mods/workspace-chrome/panel-right.svg").size(14),
          panelOpen ? "Hide right inspector" : "Show right inspector",
          () => run("layout.toggle", { id: "panel" }),
          panelOpen
        )
      )
      .child(
        iconBtn(
          "topbar-look",
          svg("mods/workspace-chrome/settings.svg").size(13),
          "Look Studio — tweak headers, veil, theme live",
          () => openOverlay({ mod: "studio-menus", kind: "popup", width: 340, height: 480, props: { mode: "look" } })
        )
      )
      // Clean divider + Window controls at the true far right!
      .when(Boolean(w?.buttons), (el) =>
        el
          .child(div().h(14).w(1).mx(3).bg(t.border))
          .child(
            iconBtn(
              "win-min",
              w.platform === "windows" ? svg("mods/tabs/win-min.svg").size(15) : svg("mods/workspace-chrome/minus.svg").size(13),
              "Minimize",
              () => run("window.minimize")
            )
          )
          .child(
            iconBtn(
              "win-max",
              w.platform === "windows"
                ? svg(`mods/tabs/${w.maximized ? "win-restore" : "win-max"}.svg`).size(15)
                : svg("mods/workspace-chrome/square.svg").size(11),
              w.maximized ? "Restore" : "Maximize",
              () => run("window.maximize")
            )
          )
          .child(
            div()
              .id("win-close")
              .size(26)
              .flex_none()
              .flex()
              .items_center()
              .justify_center()
              .rounded(6)
              .cursor_pointer()
              .text_color(t.muted)
              .hover((s) => s.bg(t.blocked).text_color("#ffffff"))
              .tooltip("Close window")
              .on_mouse_down("left", stop)
              .on_click(() => run("window.close"))
              .child(w.platform === "windows" ? svg("mods/tabs/win-close.svg").size(15) : svg("mods/pane/close.svg").size(12))
          )
      );
  }
}
