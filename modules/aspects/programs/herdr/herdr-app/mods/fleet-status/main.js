// Fleet Status: bottom status bar with hardware telemetry ticker and intervention alerts.
import { View, div, svg } from "gpui-kit";
import { h_flex } from "gpui-base";
import { spaces, agents, theme, run, window, shared, layout } from "herdr";

function find(node, id) {
  if (node?.id === id) return node;
  for (const child of node?.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

function toggleFleet() {
  const panel = find(layout(), "panel");
  const body = find(layout(), "panel-body");
  if (panel && !panel.hidden && body?.active === "fleet") {
    run("layout.hide", { id: "panel" });
    return;
  }
  run("layout.select", { stack: "panel-body", child: "fleet" });
  run("layout.show", { id: "panel" });
}

export default class FleetStatus extends View {
  render() {
    const t = theme();
    const space = spaces().find((s) => s.active);
    const list = agents();
    const blocked = list.find((a) => a.status === "blocked");
    const needsCount = list.filter((a) => a.status === "blocked").length;
    const metrics = shared("fleet.metrics");
    const loc = metrics?.local;
    const remotes = Object.values(metrics?.remotes ?? {});
    const firstRemote = remotes[0];

    const label = (icon, text) =>
      h_flex()
        .gap(6)
        .items_center()
        .child(svg(`mods/workspace-chrome/${icon}.svg`).size(13).text_color(t.muted))
        .child(div().text_color(t.muted).child(text));

    return h_flex()
      .size_full()
      .px(14)
      .gap(16)
      .items_center()
      .bg(t.chrome)
      .border_t(1)
      .border_color(t.border)
      .text_size(11.8)
      // Left: Space / Machine / Branch
      .child(label(space?.machine ? "server" : "monitor", space?.machine ?? "This computer"))
      .when(Boolean(space?.branch), (el) => el.child(label("branch", space.branch)))
      // Agent Status or Intervention Alert
      .child(
        h_flex()
          .gap(6)
          .items_center()
          .child(div().size(6).rounded(3).bg(needsCount > 0 ? t.blocked ?? t.dim : t.dim))
          .child(div().text_color(t.muted).child(`${list.length} agents`))
          .when(needsCount > 0 && Boolean(blocked), (el) =>
            el.child(
              h_flex()
                .id("intervention-alert")
                .px(6)
                .py(1)
                .gap(4)
                .rounded(4)
                .bg(t.raised)
                .hover((s) => s.bg(t.hover))
                .on_click(() => run("agent.focus", { terminal: blocked.address }))
                .child(div().font_semibold().text_color(t.blocked ?? t.accent).child(`! ${needsCount} needs you (${blocked.address})`))
            )
          )
      )
      // Divider
      .child(div().h(12).w(1).bg(t.border))
      // Center: Hardware Telemetry Ticker
      .child(
        h_flex()
          .id("fleet-ticker")
          .gap(12)
          .items_center()
          .rounded(4)
          .px(6)
          .py(2)
          .hover((s) => s.bg(t.hover))
          .on_click(() => toggleFleet())
          .child(div().font_semibold().text_size(10.5).text_color(t.dim).child("FLEET"))
          // Desktop stats
          .child(
            h_flex()
              .gap(6)
              .items_center()
              .child(div().text_color(t.muted).child("Desktop:"))
              .child(
                div()
                  .font_semibold()
                  .text_color(loc?.cpuPct > 80 ? t.blocked ?? t.accent : t.foreground)
                  .child(`${loc?.cpuPct ?? "–"}% CPU`)
              )
              .child(div().text_color(t.dim).child("·"))
              .child(div().text_color(t.foreground).child(`${loc?.memUsed ?? "–"}G RAM`))
              .when(Boolean(loc?.gpu), (el) =>
                el
                  .child(div().text_color(t.dim).child("·"))
                  .child(div().text_color(t.foreground).child(`${loc.gpu.util}% GPU (${loc.gpu.usedGiB}G)`))
              )
          )
          // Remote stats (if available)
          .when(Boolean(firstRemote), (el) =>
            el
              .child(div().h(10).w(1).bg(t.border))
              .child(
                h_flex()
                  .gap(6)
                  .items_center()
                  .child(div().text_color(t.muted).child(`${firstRemote.host || firstRemote.name}:`))
                  .child(
                    div()
                      .font_semibold()
                      .text_color(firstRemote.cpuPct > 80 ? t.blocked ?? t.accent : t.foreground)
                      .child(`${firstRemote.cpuPct ?? "–"}% CPU`)
                  )
                  .child(div().text_color(t.dim).child("·"))
                  .child(div().text_color(t.foreground).child(`${firstRemote.memUsed ?? "–"}G RAM`))
                  .when(Boolean(firstRemote.latency), (l) =>
                    l.child(div().text_size(10).text_color(t.dim).child(`(${firstRemote.latency})`))
                  )
              )
          )
      )
      // Spacer
      .child(div().flex_1())
      // Right: Command Palette
      .child(
        div()
          .id("palette")
          .text_color(t.dim)
          .hover((s) => s.text_color(t.foreground))
          .on_click(() => run("app.palette"))
          .child(`${window()?.platform === "macos" ? "⌘" : "Ctrl"} Shift P  commands`)
      );
  }
}
