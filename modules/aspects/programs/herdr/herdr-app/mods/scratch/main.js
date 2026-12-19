// Scratch terminal overlay: a persistent floating terminal for quick commands
// that does not disrupt spaces or tab splits.
// Toggled by Alt+F (via keys.json) or clicking the Scratch button in the top bar.

import { View, div, svg } from "gpui-kit";
import { h_flex } from "gpui-base";
import {
  theme,
  terminals,
  hc,
  openOverlay,
  closeOverlay,
  shared,
  setShared,
  nextCommand,
  props,
  window,
} from "herdr";

export default class Scratch extends View {
  init(_props, cx) {
    if (props()?.role !== "titlebar") {
      cx.spawn(async (cx) => {
        for (;;) {
          try {
            const cmd = await nextCommand();
            if (cmd === "toggle") {
              await this.toggle(cx);
            }
          } catch {
            break;
          }
        }
      });
    }
  }

  async close(_cx) {
    if (props()?.role === "titlebar") {
      setShared("scratch.overlay", null);
    }
  }

  async getTerminal() {
    const list = terminals();
    let term = list.find((t) => t.name === "scratch" && t.state === "live");
    if (term?.address) return term.address;

    try {
      const res = await hc([
        "run",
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

  async toggle(cx) {
    const active = shared("scratch.overlay");
    if (active) {
      closeOverlay(active);
      setShared("scratch.overlay", null);
      cx.notify();
      return;
    }

    const addr = await this.getTerminal();
    const id = openOverlay({
      kind: "dialog",
      modal: false,
      key: "scratchpad",
      width: 1230,
      height: 720,
      layout: {
        type: "column",
        children: [
          {
            id: "scratch-header",
            type: "block",
            size: { px: 32 },
            content: {
              mod: "scratch",
              props: { role: "titlebar", terminal: addr },
            },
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
    cx.notify();
  }

  renderTitlebar(t) {
    const { terminal, overlay } = props() ?? {};
    const info = terminals().find((k) => k.address === terminal || k.name === terminal);
    const cwd = info?.cwd ? info.cwd.replace(/^\/home\/[^/]+/, "~") : "";
    const shell = info?.program?.name || info?.argv?.[info.argv.length - 1]?.split("/").pop() || "terminal";

    return h_flex()
      .id("scratch-titlebar-row")
      .size_full()
      .px(12)
      .gap(8)
      .items_center()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .text_size(12)
      .child(svg("icons/shell.svg").size(14).flex_none().text_color(t.accent))
      .child(div().font_semibold().text_color(t.foreground).child("Scratchpad"))
      .child(
        div()
          .px(5)
          .py(1)
          .rounded(4)
          .bg(t.raised)
          .text_size(10.5)
          .text_color(t.muted)
          .child(terminal || "scratch")
      )
      .when(Boolean(shell), (el) =>
        el.child(div().text_size(11).text_color(t.dim).child(shell))
      )
      .when(Boolean(cwd), (el) =>
        el.child(div().truncate().text_size(11).text_color(t.dim).child(`· ${cwd}`))
      )
      .child(div().flex_1())
      .child(
        div()
          .id("scratch-btn-close")
          .size(20)
          .flex()
          .items_center()
          .justify_center()
          .rounded(4)
          .cursor_pointer()
          .text_color(t.muted)
          .hover((s) => s.bg(t.hover).text_color(t.foreground))
          .tooltip("Close overlay (Esc / Alt+F)")
          .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
          .on_click((_e, cx) => {
            if (overlay) closeOverlay(overlay);
            setShared("scratch.overlay", null);
          })
          .child("✕")
      );
  }

  renderButton(t) {
    const on = Boolean(shared("scratch.overlay"));
    return h_flex()
      .size_full()
      .items_center()
      .justify_center()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .child(
        h_flex()
          .id("scratch-toggle-btn")
          .h(26)
          .px(8)
          .gap(6)
          .rounded(6)
          .items_center()
          .text_size(12)
          .bg(on ? t.selected : t.chrome)
          .text_color(on ? t.foreground : t.muted)
          .hover((el) => el.bg(t.hover))
          .tooltip("Toggle scratchpad terminal (Alt+F)")
          .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
          .on_click((_e, cx) => this.toggle(cx))
          .child(svg("icons/shell.svg").size(14).flex_none().text_color(on ? t.foreground : t.muted))
          .child(div().child("Scratch"))
          .child(div().text_size(10).text_color(t.dim).child(window()?.platform === "macos" ? "⌥F" : "Alt+F"))
      );
  }

  render() {
    const t = theme();
    if (props()?.role === "titlebar") {
      return this.renderTitlebar(t);
    }
    return this.renderButton(t);
  }
}
