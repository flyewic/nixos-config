// A GitHub button for the tab bar: opens the right panel on the gh mod.
import { View, div, svg } from "gpui-kit";
import { h_flex } from "gpui-base";
import { layout, theme, run } from "herdr";

function find(node, id) {
  if (node?.id === id) return node;
  for (const child of node?.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

export default class GHToggle extends View {
  toggle() {
    const panel = find(layout(), "panel");
    const body = find(layout(), "panel-body");
    if (panel && !panel.hidden && body?.active === "gh") {
      run("layout.hide", { id: "panel" });
      return;
    }
    run("layout.select", { stack: "panel-body", child: "gh" });
    run("layout.show", { id: "panel" });
  }

  render() {
    const t = theme();
    const panel = find(layout(), "panel");
    const body = find(layout(), "panel-body");
    const on = Boolean(panel && !panel.hidden && body?.active === "gh");
    return h_flex()
      .size_full()
      .items_center()
      .justify_center()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .child(h_flex()
        .id("gh-toggle")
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
        .child(svg("mods/gh-toggle/github.svg").size(14).flex_none().text_color(on ? t.foreground : t.muted))
        .child(div().child("GitHub")));
  }
}
