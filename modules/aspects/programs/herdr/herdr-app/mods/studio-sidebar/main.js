// Studio Sidebar Chrome: sleek header & footer for the collapsible rail
// (46px compact rail <-> 236px expanded), without cluttering the sidebar.
import { View, div, image, svg } from "gpui-kit";
import { h_flex, v_flex } from "gpui-base";
import { theme, run, props, window, shared, setShared, updates, layout, openOverlay } from "herdr";

function find(node, id) {
  if (node?.id === id) return node;
  for (const child of node?.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

const narrow = () => (find(layout(), "sidebar")?.size?.px ?? Infinity) < 160;

function toggleRail() {
  const width = find(layout(), "sidebar")?.size?.px;
  if (!narrow()) setShared("sidebar.width", width);
  setShared("sidebar.collapsed", !narrow());
  run("layout.resize", {
    id: "sidebar",
    px: narrow() ? shared("sidebar.width") ?? 236 : window()?.platform === "macos" ? 76 : 46,
  });
}

export default class StudioSidebar extends View {
  btn(id, icon, tip, action) {
    const t = theme();
    return div()
      .id(id)
      .size(26)
      .flex_none()
      .flex()
      .items_center()
      .justify_center()
      .rounded(6)
      .cursor_pointer()
      .text_color(t.muted)
      .hover((s) => s.bg(t.hover).text_color(t.foreground))
      .tooltip(tip)
      .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
      .on_click(action)
      .child(svg(`mods/workspace-chrome/${icon}.svg`).size(14));
  }

  render() {
    const t = theme();
    const collapsed = narrow();
    const role = props()?.role ?? "header";

    if (role === "footer") {
      const row = (id, icon, label, dim, action) =>
        h_flex()
          .id(id)
          .h(26)
          .px(8)
          .gap(8)
          .items_center()
          .rounded(7)
          .cursor_pointer()
          .when(collapsed, (el) => el.relative().w(30).px(0).justify_center().tooltip(label))
          .text_color(dim ? t.dim : t.muted)
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .on_click(action)
          .child(svg(`mods/workspace-chrome/${icon}.svg`).size(13))
          .when(!collapsed, (el) => el.child(div().text_size(12).child(label)));

      const ready = div().size(6).rounded_full().bg(t.accent);

      return v_flex()
        .size_full()
        .bg(t.chrome)
        .border_t(1)
        .border_color(t.border)
        .px(collapsed ? 0 : 8)
        .py(5)
        .gap(2)
        .when(collapsed, (el) => el.items_center())
        .child(
          row("studio-look-footer", "layers", "Look Studio", false, () =>
            openOverlay({ mod: "studio-menus", kind: "popup", width: 340, height: 480, props: { mode: "look" } })
          )
        )
        .child(
          row("studio-settings", "settings", "Settings", true, () => run("app.settings")).when(
            Boolean(updates().app.ready),
            (el) => el.child(collapsed ? ready.absolute().top(4).right(5) : ready)
          )
        );
    }

    return h_flex()
      .size_full()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .pl(collapsed ? 8 : 12)
      .pr(8)
      .gap(4)
      .items_center()
      .when(window()?.platform === "macos" && !window()?.fullscreen && !collapsed, (el) => el.pl(76))
      .when(!collapsed, (el) =>
        el.child(
          h_flex()
            .flex_1()
            .gap(8)
            .items_center()
            .child(image("frame/welcome/herdr.png").size(18).rounded(4))
            .child(div().text_size(13).font_semibold().text_color(t.foreground).child("Herdr"))
        )
      )
      .when(!collapsed, (el) =>
        el.child(
          this.btn("sidebar-add-machine", "plus", "Add remote machine", () => run("mod.open", { name: "machine-add" }))
        )
      )
      .when(!(collapsed && window()?.platform === "macos"), (el) =>
        el.child(
          this.btn(
            "sidebar-rail-toggle",
            "sidebar",
            collapsed ? "Expand sidebar" : "Collapse to compact rail",
            toggleRail
          )
        )
      );
  }
}
