// Studio Menus: fluid popovers (Tools launcher, Agent Triage, Settled Tabs,
// Quick Fleet, Live Look Studio), integrated Right Inspector header, and
// draggable Floating Window titlebar.
import { View, div, svg, image } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import {
  spaces,
  agents,
  panes,
  theme,
  run,
  props,
  layout,
  shared,
  openOverlay,
  closeOverlay,
  appHome,
  readTextFile,
} from "herdr";
import * as fs from "fs/promises";

function openFloatingTool(modName, title, width = 520, height = 620) {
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

function find(node, id) {
  if (node?.id === id) return node;
  for (const child of node?.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

function findTabBlock(node) {
  if (!node) return null;
  if (node.content?.tab) return node;
  for (const child of node.children ?? []) {
    const found = findTabBlock(child);
    if (found) return found;
  }
  return null;
}

function bar(pct, color, t) {
  const p = Math.max(2, Math.min(100, Math.round(pct || 0)));
  const rem = 100 - p;
  return h_flex()
    .h(4)
    .w_full()
    .rounded(2)
    .bg(t.raised)
    .child(div().h(4).flex_grow(p).rounded(2).bg(color))
    .when(rem > 0, (el) => el.child(div().h(4).flex_grow(rem)));
}

const INSPECTOR_TABS = [
  { id: "files", label: "Files", icon: "mods/files/file.svg", mod: "files", title: "Files", w: 460, h: 620 },
  { id: "changes", label: "Changes", icon: "mods/changes/changes.svg", mod: "changes", title: "Changes", w: 540, h: 640 },
  { id: "gh", label: "GitHub", icon: "icons/gh.svg", mod: "gh", title: "GitHub", w: 560, h: 640 },
  { id: "notes", label: "Notes", icon: "mods/workspace-chrome/file-text.svg", mod: "notes", title: "Notes", w: 520, h: 600 },
  { id: "fleet", label: "Fleet", icon: "mods/workspace-chrome/monitor.svg", mod: "fleet", title: "Fleet Monitor", w: 500, h: 540 },
];

const STATUS_RANK = { blocked: 0, done: 1, working: 2, idle: 3 };

async function patchStudioLayout(mutator) {
  const file = `${appHome()}/layouts/studio.json`;
  const raw = await readTextFile(file);
  if (!raw) return;
  const doc = JSON.parse(raw);
  mutator(doc);
  await fs.writeFile(file, JSON.stringify(doc, null, 2) + "\n", "utf8");
}

export default class StudioMenus extends View {
  dockTool(childId, overlayId) {
    if (overlayId) closeOverlay(overlayId);
    run("layout.select", { stack: "panel-body", child: childId });
    run("layout.show", { id: "panel" });
  }

  floatTool(tool, overlayId) {
    if (overlayId) closeOverlay(overlayId);
    openFloatingTool(tool.mod, tool.title, tool.w, tool.h);
  }

  renderHeader(title, subtitle, overlayId, t, extra = null) {
    return h_flex()
      .px(12)
      .pt(10)
      .pb(8)
      .gap(8)
      .items_center()
      .border_b(1)
      .border_color(t.border)
      .child(
        v_flex()
          .flex_1()
          .min_w(0)
          .gap(1)
          .child(div().text_size(12.5).font_semibold().text_color(t.foreground).child(title))
          .when(Boolean(subtitle), (el) => el.child(div().text_size(10.5).text_color(t.dim).truncate().child(subtitle)))
      )
      .when(Boolean(extra), (el) => el.child(extra))
      .when(Boolean(overlayId), (el) =>
        el.child(
          div()
            .id("menu-close")
            .size(22)
            .flex()
            .items_center()
            .justify_center()
            .rounded(5)
            .cursor_pointer()
            .text_color(t.dim)
            .hover((s) => s.bg(t.hover).text_color(t.foreground))
            .on_click(() => closeOverlay(overlayId))
            .child(svg("mods/pane/close.svg").size(12))
        )
      );
  }

  // 1. Fluid Tools Launcher Popover
  renderTools(p, t) {
    const root = layout();
    const panel = find(root, "panel");
    const body = find(root, "panel-body");
    const dockedId = panel && !panel.hidden ? body?.active : null;

    const toolRow = (tool, shortcut) => {
      const isDocked = dockedId === tool.id;
      return h_flex()
        .id(`tool-row-${tool.id}`)
        .px(10)
        .py(7)
        .gap(8)
        .items_center()
        .rounded(7)
        .bg(isDocked ? t.raised : t.popover)
        .hover((s) => s.bg(t.hover))
        .child(svg(tool.icon).size(14).flex_none().text_color(isDocked ? t.accent : t.muted))
        .child(
          v_flex()
            .id(`tool-float-${tool.id}`)
            .flex_1()
            .min_w(0)
            .cursor_pointer()
            .on_click(() => this.floatTool(tool, p.overlay))
            .child(
              h_flex()
                .gap(6)
                .items_center()
                .child(div().text_size(12.2).font_medium().text_color(t.foreground).child(tool.title))
                .when(Boolean(shortcut), (el) => el.child(div().text_size(10).text_color(t.dim).child(shortcut)))
            )
        )
        .child(
          div()
            .id(`tool-btn-float-${tool.id}`)
            .px(6)
            .py(2)
            .rounded(5)
            .cursor_pointer()
            .bg(t.surface)
            .border(1)
            .border_color(t.border)
            .text_size(10.5)
            .text_color(t.muted)
            .hover((s) => s.bg(t.selected).text_color(t.foreground))
            .tooltip(`Open ${tool.title} as a draggable floating window`)
            .on_click(() => this.floatTool(tool, p.overlay))
            .child("Float")
        )
        .child(
          div()
            .id(`tool-btn-dock-${tool.id}`)
            .px(6)
            .py(2)
            .rounded(5)
            .cursor_pointer()
            .bg(isDocked ? t.accent + "26" : t.surface)
            .border(1)
            .border_color(isDocked ? t.accent : t.border)
            .text_size(10.5)
            .text_color(isDocked ? t.accent : t.muted)
            .hover((s) => s.bg(t.selected).text_color(t.foreground))
            .tooltip(isDocked ? `Hide docked ${tool.title}` : `Dock ${tool.title} in right inspector`)
            .on_click(() => {
              if (isDocked) {
                closeOverlay(p.overlay);
                run("layout.hide", { id: "panel" });
              } else {
                this.dockTool(tool.id, p.overlay);
              }
            })
            .child(isDocked ? "Docked" : "Dock")
        );
    };

    const quickAction = (id, icon, title, hint, action) =>
      h_flex()
        .id(id)
        .px(10)
        .py(7)
        .gap(8)
        .items_center()
        .rounded(7)
        .cursor_pointer()
        .hover((s) => s.bg(t.hover))
        .on_click(action)
        .child(svg(icon).size(14).flex_none().text_color(t.muted))
        .child(div().flex_1().text_size(12.2).text_color(t.foreground).child(title))
        .when(Boolean(hint), (el) => el.child(div().text_size(10.5).text_color(t.dim).child(hint)));

    return v_flex()
      .id("studio-tools-menu")
      .w_full()
      .h(384)
      .min_h(0)
      .bg(t.popover)
      .child(this.renderHeader("Tools & Panels", "Float over terminals or dock on the right", p.overlay, t))
      .child(
        v_flex()
          .flex_1()
          .min_h(0)
          .overflow_y_scrollbar()
          .p(8)
          .gap(3)
          .child(toolRow(INSPECTOR_TABS[0], ""))
          .child(toolRow(INSPECTOR_TABS[1], ""))
          .child(toolRow(INSPECTOR_TABS[2], "Alt+G"))
          .child(toolRow(INSPECTOR_TABS[3], "Alt+O"))
          .child(toolRow(INSPECTOR_TABS[4], ""))
          .child(div().h(1).my(4).bg(t.border))
          .child(
            quickAction("tool-usage", "mods/workspace-chrome/clock.svg", "Provider Usage (incl. Gemini)", "Alt+U", () => {
              closeOverlay(p.overlay);
              openOverlay({ mod: "provider-usage", kind: "popup", width: 350, height: 430, props: { mode: "popover" } });
            })
          )
          .child(
            quickAction("tool-scratch", "icons/shell.svg", "Floating Scratchpad Terminal", "Alt+F", () => {
              closeOverlay(p.overlay);
              run("studio-topbar.scratch");
            })
          )
          .child(
            quickAction("tool-look", "mods/workspace-chrome/settings.svg", "Look Studio (headers, veil, theme)", "", () => {
              closeOverlay(p.overlay);
              openOverlay({ mod: "studio-menus", kind: "popup", width: 330, height: 430, props: { mode: "look" } });
            })
          )
      );
  }

  // 2. Agent Triage Popover
  renderAgents(p, t) {
    const sorted = [...agents()].sort((a, b) => {
      if (a.pinned !== b.pinned) return a.pinned ? -1 : 1;
      const ra = STATUS_RANK[a.status] ?? 9;
      const rb = STATUS_RANK[b.status] ?? 9;
      if (ra !== rb) return ra - rb;
      return (b.seq ?? 0) - (a.seq ?? 0);
    });

    const row = (a) => {
      const tone = t[a.status] ?? t.muted;
      const name = a.pane_name || a.title || a.program?.name || a.address;
      return h_flex()
        .id(`triage-${a.address}`)
        .px(10)
        .py(7)
        .gap(8)
        .items_center()
        .rounded(7)
        .bg(a.focused ? t.raised : t.surface)
        .border(1)
        .border_color(a.status === "blocked" ? t.blocked + "66" : t.border)
        .hover((s) => s.bg(t.hover))
        .child(
          a.status === "working"
            ? svg("mods/workspace-chrome/spinner.svg").size(12).flex_none().text_color(t.working).spin(900)
            : div().size(7).flex_none().rounded_full().bg(tone)
        )
        .when(Boolean(a.program?.icon), (el) =>
          el.child(a.program.tint ? svg(a.program.icon).size(13).text_color(t.muted) : image(a.program.icon).size(13))
        )
        .child(
          v_flex()
            .id(`triage-go-${a.address}`)
            .flex_1()
            .min_w(0)
            .gap(1)
            .cursor_pointer()
            .on_click(() => {
              closeOverlay(p.overlay);
              run("agent.focus", { terminal: a.address });
            })
            .child(div().text_size(12).font_medium().text_color(t.foreground).truncate().child(name))
            .child(
              div()
                .text_size(10.2)
                .text_color(t.dim)
                .truncate()
                .child(`${a.space_name} · ${a.tab_name} · ${a.status}`)
            )
        )
        .child(
          div()
            .id(`triage-peek-${a.address}`)
            .px(6)
            .py(2)
            .rounded(5)
            .cursor_pointer()
            .bg(t.chrome)
            .text_size(10.5)
            .text_color(t.muted)
            .hover((s) => s.bg(t.selected).text_color(t.foreground))
            .tooltip("Peek terminal without switching spaces")
            .on_click(() => {
              closeOverlay(p.overlay);
              run("terminal.peek", { terminal: a.address });
            })
            .child("Peek")
        )
        .child(
          div()
            .id(`triage-pin-${a.address}`)
            .size(22)
            .flex()
            .items_center()
            .justify_center()
            .rounded(5)
            .cursor_pointer()
            .text_color(a.pinned ? t.accent : t.dim)
            .hover((s) => s.bg(t.selected).text_color(t.foreground))
            .tooltip(a.pinned ? "Unpin agent" : "Pin agent to top")
            .on_click(() => run("terminal.pin", { terminal: a.address, pinned: !a.pinned }))
            .child(svg(`mods/workspace-chrome/${a.pinned ? "pin-off" : "pin"}.svg`).size(12))
        );
    };

    return v_flex()
      .id("studio-agents-popover")
      .w_full()
      .h(Math.min(370, 76 + Math.max(1, sorted.length) * 56))
      .min_h(0)
      .bg(t.popover)
      .child(this.renderHeader("Agent Triage", `${sorted.length} active · sorted by urgency`, p.overlay, t))
      .child(
        v_flex()
          .flex_1()
          .min_h(0)
          .overflow_y_scrollbar()
          .p(10)
          .gap(6)
          .children(sorted.map(row))
          .when(sorted.length === 0, (el) =>
            el.child(div().py(18).text_center().text_size(12).text_color(t.dim).child("No running agents"))
          )
      );
  }

  // 3. Settled Tabs Popover
  renderSettled(p, t) {
    const space = spaces().find((s) => s.active);
    const settled = (space?.tabs ?? []).filter((tab) => tab.settled && !tab.active);

    const restoreAll =
      settled.length > 1
        ? div()
            .id("restore-all-settled")
            .px(7)
            .py(3)
            .rounded(5)
            .cursor_pointer()
            .bg(t.surface)
            .border(1)
            .border_color(t.border)
            .text_size(10.5)
            .text_color(t.muted)
            .hover((s) => s.bg(t.hover).text_color(t.foreground))
            .on_click(() => {
              for (const tab of settled) run("tab.unsettle", { id: tab.id });
              closeOverlay(p.overlay);
            })
            .child("Restore all")
        : null;

    return v_flex()
      .id("studio-settled-popover")
      .w_full()
      .h(Math.min(290, 76 + Math.max(1, settled.length) * 42))
      .min_h(0)
      .bg(t.popover)
      .child(this.renderHeader("Settled Tabs", "Archived on this screen · still running", p.overlay, t, restoreAll))
      .child(
        v_flex()
          .flex_1()
          .min_h(0)
          .overflow_y_scrollbar()
          .p(8)
          .gap(4)
          .children(
            settled.map((tab) => {
              const lead = panes().find((x) => x.tab === tab.id);
              const name = tab.named ? tab.name : lead?.program?.name ?? `Tab ${tab.index}`;
              return h_flex()
                .id(`settled-item-${tab.id}`)
                .px(10)
                .py(7)
                .gap(8)
                .items_center()
                .rounded(7)
                .cursor_pointer()
                .bg(t.surface)
                .border(1)
                .border_color(t.border)
                .hover((s) => s.bg(t.hover))
                .on_click(() => {
                  run("tab.unsettle", { id: tab.id });
                  run("tab.select", { id: tab.id });
                  closeOverlay(p.overlay);
                })
                .when(Boolean(tab.status), (el) => el.child(div().size(6).rounded_full().bg(t[tab.status] ?? t.dim)))
                .child(div().flex_1().truncate().text_size(12).text_color(t.foreground).child(name))
                .child(div().text_size(10.5).text_color(t.dim).child(`${tab.panes}p`));
            })
          )
          .when(settled.length === 0, (el) =>
            el.child(div().py(18).text_center().text_size(12).text_color(t.dim).child("No settled tabs in this space"))
          )
      );
  }

  // 4. Quick Fleet Popover
  renderFleet(p, t) {
    const metrics = shared("fleet.metrics") ?? {};
    const loc = metrics.local;
    const remotes = Object.values(metrics.remotes ?? {});
    const fleetTool = INSPECTOR_TABS[4];

    const actions = h_flex()
      .gap(4)
      .child(
        div()
          .id("fleet-pop-float")
          .px(7)
          .py(3)
          .rounded(5)
          .cursor_pointer()
          .bg(t.surface)
          .border(1)
          .border_color(t.border)
          .text_size(10.5)
          .text_color(t.muted)
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .on_click(() => this.floatTool(fleetTool, p.overlay))
          .child("Float")
      )
      .child(
        div()
          .id("fleet-pop-dock")
          .px(7)
          .py(3)
          .rounded(5)
          .cursor_pointer()
          .bg(t.surface)
          .border(1)
          .border_color(t.border)
          .text_size(10.5)
          .text_color(t.muted)
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .on_click(() => this.dockTool("fleet", p.overlay))
          .child("Dock")
      );

    const fleetH = Math.min(400, 76 + (loc ? 175 : 40) + remotes.length * 70);
    return v_flex()
      .id("studio-fleet-popover")
      .w_full()
      .h(fleetH)
      .min_h(0)
      .bg(t.popover)
      .child(this.renderHeader("System Fleet", "Live hardware telemetry", p.overlay, t, actions))
      .child(
        v_flex()
          .flex_1()
          .min_h(0)
          .overflow_y_scrollbar()
          .p(10)
          .gap(8)
          .when(Boolean(loc), (el) =>
            el.child(
              v_flex()
                .p(10)
                .gap(7)
                .rounded(8)
                .bg(t.surface)
                .border(1)
                .border_color(t.border)
                .child(
                  h_flex()
                    .items_center()
                    .gap(6)
                    .child(div().size(6).rounded_full().bg(t.done))
                    .child(div().flex_1().text_size(12.2).font_semibold().text_color(t.foreground).child(loc.name ?? "Desktop"))
                    .child(div().text_size(10.5).text_color(t.dim).child(loc.host ?? ""))
                )
                .child(
                  v_flex()
                    .gap(3)
                    .child(
                      h_flex()
                        .justify_between()
                        .text_size(11)
                        .child(div().text_color(t.muted).child("CPU"))
                        .child(div().font_semibold().text_color(t.foreground).child(`${loc.cpuPct ?? 0}%`))
                    )
                    .child(bar(loc.cpuPct, loc.cpuPct > 80 ? t.blocked : t.accent, t))
                )
                .child(
                  v_flex()
                    .gap(3)
                    .child(
                      h_flex()
                        .justify_between()
                        .text_size(11)
                        .child(div().text_color(t.muted).child("Memory"))
                        .child(div().font_semibold().text_color(t.foreground).child(`${loc.memUsed} / ${loc.memTotal} GiB (${loc.memPct}%)`))
                    )
                    .child(bar(loc.memPct, loc.memPct > 85 ? t.blocked : t.working, t))
                )
                .when(Boolean(loc.gpu), (g) =>
                  g.child(
                    v_flex()
                      .gap(3)
                      .child(
                        h_flex()
                          .justify_between()
                          .text_size(11)
                          .child(div().text_color(t.muted).child(loc.gpu.name ?? "GPU"))
                          .child(
                            div()
                              .font_semibold()
                              .text_color(t.foreground)
                              .child(`${loc.gpu.util}% · ${loc.gpu.usedGiB}/${loc.gpu.totalGiB}G ${loc.gpu.temp ?? ""}`)
                          )
                      )
                      .child(bar(loc.gpu.util, t.done, t))
                  )
                )
            )
          )
          .children(
            remotes.map((r) =>
              v_flex()
                .p(10)
                .gap(4)
                .rounded(8)
                .bg(t.surface)
                .border(1)
                .border_color(t.border)
                .child(
                  h_flex()
                    .items_center()
                    .gap(6)
                    .child(div().size(6).rounded_full().bg(r.state === "unreachable" ? t.blocked : t.done))
                    .child(div().flex_1().text_size(12).font_semibold().text_color(t.foreground).child(r.host || r.name))
                    .child(div().text_size(10.5).text_color(t.dim).child(r.state === "unreachable" ? "offline" : `${r.cpuPct ?? "–"}% · ${r.memUsed ?? "–"}G`))
                )
                .when(Boolean(r.error), (er) => er.child(div().text_size(10).text_color(t.dim).truncate().child(r.error)))
            )
          )
      );
  }

  // 5. Live Look Studio Popover (play with pane headers, veil, lone framing, theme, font!)
  renderLook(p, t) {
    const root = layout() ?? {};
    const tabBlock = findTabBlock(root);
    const pane = tabBlock?.content?.pane ?? {};
    const header = pane.header ?? null;
    const curHeader = !header
      ? "hidden"
      : header.position === "bottom"
        ? "bottom"
        : header.reveal === "hover"
          ? "hover"
          : "always";
    const curVeil = pane.veil ?? 0;
    const curLone = pane.lone ?? false;
    const curUiFont = root.ui_font ?? "Geist";
    const curTheme = typeof root.theme === "string" ? root.theme : "discord-studio";

    const applyLayout = (mutator) => {
      patchStudioLayout(mutator).catch(() => {});
    };

    const chip = (id, label, active, onClick) =>
      div()
        .id(id)
        .px(8)
        .py(5)
        .rounded(6)
        .cursor_pointer()
        .border(1)
        .border_color(active ? t.accent : t.border)
        .bg(active ? t.accent + "24" : t.surface)
        .text_size(11.2)
        .font_medium()
        .text_color(active ? t.foreground : t.muted)
        .hover((s) => s.bg(t.hover).text_color(t.foreground))
        .on_click(onClick)
        .child(label);

    const section = (title, items) =>
      v_flex()
        .gap(6)
        .child(div().text_size(10.5).font_semibold().text_color(t.muted).child(title))
        .child(h_flex().flex_wrap().gap(5).children(items));

    return v_flex()
      .id("studio-look-popover")
      .w_full()
      .h(465)
      .min_h(0)
      .bg(t.popover)
      .child(this.renderHeader("Look Studio", "Live tweaks — saved to layouts/studio.json", p.overlay, t))
      .child(
        v_flex()
          .flex_1()
          .min_h(0)
          .overflow_y_scrollbar()
          .p(12)
          .gap(12)
          .child(
            section("PANE HEADERS", [
              chip("hdr-hover", "Hover overlay", curHeader === "hover", () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) tb.content.pane.header = { content: { mod: "pane" }, height: 28, position: "top", reveal: "hover" };
                })
              ),
              chip("hdr-always", "Always slim", curHeader === "always", () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) tb.content.pane.header = { content: { mod: "pane" }, height: 26, position: "top", reveal: "always" };
                })
              ),
              chip("hdr-bottom", "Bottom bar", curHeader === "bottom", () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) tb.content.pane.header = { content: { mod: "pane" }, height: 26, position: "bottom", reveal: "always" };
                })
              ),
              chip("hdr-hidden", "Hidden (zen)", curHeader === "hidden", () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) delete tb.content.pane.header;
                })
              ),
            ])
          )
          .child(
            section("UNFOCUSED PANE DIMMING (VEIL)", [
              chip("veil-0", "Off", curVeil === 0, () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) delete tb.content.pane.veil;
                })
              ),
              chip("veil-20", "Subtle 20%", Math.abs(curVeil - 0.2) < 0.05, () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) tb.content.pane.veil = 0.2;
                })
              ),
              chip("veil-35", "Focused 35%", curVeil >= 0.3, () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) tb.content.pane.veil = 0.35;
                })
              ),
            ])
          )
          .child(
            section("SINGLE PANE FRAME", [
              chip("lone-off", "Borderless Zen", !curLone, () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) tb.content.pane.lone = false;
                })
              ),
              chip("lone-on", "Framed Card", Boolean(curLone), () =>
                applyLayout((doc) => {
                  const tb = findTabBlock(doc);
                  if (tb) tb.content.pane.lone = true;
                })
              ),
            ])
          )
          .child(
            section("THEME", [
              ...["discord-studio", "discord-dark", "discord-onyx", "graphite", "ink", "moss"].map((name) =>
                chip(`theme-${name}`, name, curTheme === name, () => {
                  applyLayout((doc) => {
                    doc.theme = name;
                  });
                  run("app.theme", { name });
                })
              ),
            ])
          )
          .child(
            section("UI FONT", [
              chip("font-geist", "Geist (Sans)", curUiFont === "Geist", () =>
                applyLayout((doc) => {
                  doc.ui_font = "Geist";
                })
              ),
              chip("font-jb", "JetBrains Mono", curUiFont === "JetBrains Mono", () =>
                applyLayout((doc) => {
                  doc.ui_font = "JetBrains Mono";
                })
              ),
            ])
          )
      );
  }

  // 6. Integrated Right Inspector Segmented Header
  renderInspectorHeader(t) {
    const body = find(layout(), "panel-body");
    const activeId = body?.active ?? "files";
    const activeTool = INSPECTOR_TABS.find((x) => x.id === activeId) ?? INSPECTOR_TABS[0];

    return h_flex()
      .id("studio-inspector-hdr")
      .size_full()
      .px(6)
      .gap(2)
      .items_center()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .child(
        h_flex()
          .flex_1()
          .min_w(0)
          .gap(2)
          .items_center()
          .children(
            INSPECTOR_TABS.map((tab) => {
              const on = activeId === tab.id;
              return h_flex()
                .id(`insp-tab-${tab.id}`)
                .h(24)
                .px(7)
                .gap(4)
                .items_center()
                .rounded(5)
                .cursor_pointer()
                .bg(on ? t.raised : t.chrome)
                .border(1)
                .border_color(on ? t.border : t.chrome)
                .text_size(11.2)
                .font_medium()
                .text_color(on ? t.foreground : t.muted)
                .hover((s) => s.bg(t.hover).text_color(t.foreground))
                .on_click(() => run("layout.select", { stack: "panel-body", child: tab.id }))
                .child(svg(tab.icon).size(12).flex_none().text_color(on ? t.accent : t.dim))
                .child(tab.label);
            })
          )
      )
      .child(
        div()
          .id("insp-popout")
          .size(22)
          .flex()
          .items_center()
          .justify_center()
          .rounded(5)
          .cursor_pointer()
          .text_size(12)
          .text_color(t.dim)
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .tooltip(`Pop ${activeTool.title} out as a floating window`)
          .on_click(() => {
            run("layout.hide", { id: "panel" });
            openFloatingTool(activeTool.mod, activeTool.title, activeTool.w, activeTool.h);
          })
          .child("↗")
      )
      .child(
        div()
          .id("insp-close")
          .size(22)
          .flex()
          .items_center()
          .justify_center()
          .rounded(5)
          .cursor_pointer()
          .text_color(t.dim)
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .tooltip("Hide inspector")
          .on_click(() => run("layout.hide", { id: "panel" }))
          .child(svg("mods/pane/close.svg").size(12))
      );
  }

  // 7. Floating Window Draggable Titlebar
  renderFloatHeader(p, t) {
    const stop = (_e, cx) => cx.stop_propagation();
    const dockable = INSPECTOR_TABS.find((x) => x.mod === p.modName);

    return h_flex()
      .id(`float-bar-${p.modName}`)
      .size_full()
      .px(12)
      .gap(8)
      .items_center()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .when(Boolean(dockable?.icon), (el) => el.child(svg(dockable.icon).size(13).text_color(t.accent)))
      .child(div().flex_1().text_size(12).font_semibold().text_color(t.foreground).child(p.title ?? p.modName ?? "Tool"))
      .when(Boolean(dockable), (el) =>
        el.child(
          div()
            .id(`float-dock-${p.modName}`)
            .px(7)
            .py(2)
            .rounded(5)
            .cursor_pointer()
            .bg(t.surface)
            .border(1)
            .border_color(t.border)
            .text_size(10.5)
            .text_color(t.muted)
            .hover((s) => s.bg(t.hover).text_color(t.foreground))
            .tooltip("Dock into right side inspector")
            .on_mouse_down("left", stop)
            .on_click(() => this.dockTool(dockable.id, p.overlay))
            .child("Dock")
        )
      )
      .child(
        div()
          .id(`float-close-${p.modName}`)
          .size(22)
          .flex()
          .items_center()
          .justify_center()
          .rounded(5)
          .cursor_pointer()
          .text_color(t.dim)
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .tooltip("Close floating window")
          .on_mouse_down("left", stop)
          .on_click(() => {
            if (p.overlay) closeOverlay(p.overlay);
          })
          .child(svg("mods/pane/close.svg").size(12))
      );
  }

  render() {
    const t = theme();
    const p = props() ?? {};
    if (p.mode === "inspector-header") return this.renderInspectorHeader(t);
    if (p.mode === "float-header") return this.renderFloatHeader(p, t);
    if (p.mode === "agents") return this.renderAgents(p, t);
    if (p.mode === "settled") return this.renderSettled(p, t);
    if (p.mode === "fleet") return this.renderFleet(p, t);
    if (p.mode === "look") return this.renderLook(p, t);
    return this.renderTools(p, t);
  }
}
