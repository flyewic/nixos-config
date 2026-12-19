// Fleet button for the tab bar: toggles the right panel to the fleet monitor.
import { View, div, svg } from "gpui-kit";
import { h_flex } from "gpui-base";
import { layout, theme, run, shared } from "herdr";

function find(node, id) {
  if (node?.id === id) return node;
  for (const child of node?.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

export default class FleetToggle extends View {
  toggle() {
    const panel = find(layout(), "panel");
    const body = find(layout(), "panel-body");
    if (panel && !panel.hidden && body?.active === "fleet") {
      run("layout.hide", { id: "panel" });
      return;
    }
    run("layout.select", { stack: "panel-body", child: "fleet" });
    run("layout.show", { id: "panel" });
  }

  render() {
    const t = theme();
    const panel = find(layout(), "panel");
    const body = find(layout(), "panel-body");
    const on = Boolean(panel && !panel.hidden && body?.active === "fleet");
    const metrics = shared("fleet.metrics");
    const loc = metrics?.local;

    return h_flex()
      .size_full()
      .items_center()
      .justify_center()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .child(
        h_flex()
          .id("fleet-toggle")
          .h(26)
          .px(8)
          .gap(6)
          .rounded(6)
          .items_center()
          .text_size(12)
          .bg(on ? t.selected : t.chrome)
          .text_color(on ? t.foreground : t.muted)
          .hover((el) => el.bg(t.hover))
          .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
          .on_click(() => this.toggle())
          .child(svg("mods/workspace-chrome/server.svg").size(13).flex_none().text_color(on ? t.foreground : t.muted))
          .child(div().child("Fleet"))
          .when(Boolean(loc?.cpuPct), (el) =>
            el.child(
              div()
                .size(6)
                .rounded_full()
                .bg(loc.cpuPct > 80 ? t.blocked ?? t.accent : t.done ?? t.accent)
            )
          )
      );
  }
}
