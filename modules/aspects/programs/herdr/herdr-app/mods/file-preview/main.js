// File Preview pane/window: syntax-highlighted readonly code viewer and
// rendered Markdown preview with live folder watching for local files.
import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex, Editor, EditorState, TextView } from "gpui-base";
import {
  props,
  readTextFile,
  watchFolder,
  theme,
  settings,
  home,
  run,
  closeOverlay,
  checking,
} from "herdr";

const LANG = {
  md: "markdown",
  markdown: "markdown",
  mdx: "markdown",
  js: "javascript",
  mjs: "javascript",
  cjs: "javascript",
  jsx: "javascript",
  ts: "typescript",
  tsx: "typescript",
  rs: "rust",
  py: "python",
  sh: "bash",
  zsh: "bash",
  yml: "yaml",
  jsonc: "json",
};

function shortPath(p) {
  if (!p) return "";
  const h = home();
  return p === h ? "~" : p.startsWith(h + "/") ? "~" + p.slice(h.length) : p;
}

function parentDir(p) {
  if (!p) return null;
  const idx = p.lastIndexOf("/");
  return idx > 0 ? p.slice(0, idx) : null;
}

export default class FilePreview extends View {
  init(p, cx) {
    this.path = p?.path ?? "";
    this.line = p?.line ?? null;
    this.machine = p?.machine ?? null;
    this.ext = this.path.includes(".") ? this.path.split(".").pop().toLowerCase() : "txt";
    this.isMd = ["md", "markdown", "mdx"].includes(this.ext);
    this.mode = this.isMd ? "rendered" : "source";
    this.wrap = true;
    this.text = null;
    this.error = null;
    this.code = null;
    this.watch = null;

    if (checking() || !this.path) return;
    this.load(cx);

    // Watch local parent folder so agent edits refresh live.
    const dir = !this.machine ? parentDir(this.path) : null;
    if (dir) {
      cx.spawn(async (cx) => {
        for (;;) {
          try {
            this.watch = watchFolder(dir);
            const changed = await this.watch;
            if (!changed.length) break;
            if (changed.includes(dir) || changed.includes(this.path)) {
              this.load(cx);
            }
          } catch {
            break;
          }
        }
      });
    }
  }

  async close() {
    try {
      this.watch?.cancel();
    } catch {}
    try {
      this.code?.release();
    } catch {}
  }

  buildEditor(text) {
    try {
      this.code?.release();
    } catch {}
    const t = theme();
    const bounded = text.length > 400000 ? text.slice(0, 400000) + "\n… (file truncated)" : text;
    this.code = EditorState.new({
      language: LANG[this.ext] ?? this.ext,
      readonly: true,
      value: bounded,
      syntax: {
        keyword: t.ansi5,
        string: t.ansi2,
        comment: t.dim,
        function: t.ansi4,
        type: t.ansi3,
        number: t.ansi1,
        constant: t.ansi6,
        heading: t.accent,
        strong: t.foreground,
        emphasis: t.ansi3,
        code: t.ansi2,
        quote: t.muted,
        list: t.ansi6,
        link: t.ansi4,
      },
    });
    this.code.set_soft_wrap(this.wrap);
  }

  load(cx) {
    cx.spawn(async (cx) => {
      try {
        const text = await readTextFile(this.path, { on: this.machine });
        if (text === null) {
          this.error = "File not found";
          this.text = null;
        } else if (text.includes("\0")) {
          this.error = "Binary file — text preview unavailable";
          this.text = null;
        } else {
          this.error = null;
          this.text = text;
          this.buildEditor(text);
        }
      } catch (e) {
        this.error = `Cannot read file: ${e?.message ?? e}`;
      } finally {
        cx.notify();
      }
    });
  }

  render(cx) {
    const t = theme();
    const p = props() ?? {};
    const s = settings();
    const filename = this.path.split(/[\\/]/).pop() || "Preview";
    const stop = (_e, cx) => cx.stop_propagation();

    const chip = (id, label, active, action) =>
      div()
        .id(id)
        .px(7)
        .py(2)
        .rounded(5)
        .cursor_pointer()
        .bg(active ? t.raised : t.chrome)
        .border(1)
        .border_color(active ? t.border : t.chrome)
        .text_size(11)
        .text_color(active ? t.foreground : t.muted)
        .hover((st) => st.bg(t.hover).text_color(t.foreground))
        .on_mouse_down("left", stop)
        .on_click(action)
        .child(label);

    return v_flex()
      .id("file-preview-root")
      .size_full()
      .bg(t.background)
      .child(
        h_flex()
          .h(34)
          .flex_none()
          .px(12)
          .gap(8)
          .items_center()
          .bg(t.chrome)
          .border_b(1)
          .border_color(t.border)
          .child(svg("mods/files/file.svg").size(13).flex_none().text_color(t.accent))
          .child(div().text_size(12.2).font_semibold().text_color(t.foreground).truncate().child(filename))
          .when(Boolean(this.line), (el) =>
            el.child(
              div()
                .px(5)
                .py(1)
                .rounded(4)
                .bg(t.accent + "22")
                .text_size(10.5)
                .font_semibold()
                .text_color(t.accent)
                .child(`:${this.line}`)
            )
          )
          .child(div().flex_1().min_w(0).truncate().text_size(11).text_color(t.dim).child(shortPath(this.path)))
          .when(this.isMd, (el) =>
            el
              .child(
                chip("fp-rendered", "Preview", this.mode === "rendered", (_e, cx) => {
                  this.mode = "rendered";
                  cx.notify();
                })
              )
              .child(
                chip("fp-source", "Source", this.mode === "source", (_e, cx) => {
                  this.mode = "source";
                  cx.notify();
                })
              )
          )
          .when(this.mode === "source", (el) =>
            el.child(
              chip("fp-wrap", "Wrap", this.wrap, (_e, cx) => {
                this.wrap = !this.wrap;
                this.code?.set_soft_wrap(this.wrap);
                cx.notify();
              })
            )
          )
          .child(
            div()
              .id("fp-refresh")
              .size(22)
              .flex()
              .items_center()
              .justify_center()
              .rounded(5)
              .cursor_pointer()
              .text_color(t.dim)
              .hover((st) => st.bg(t.hover).text_color(t.foreground))
              .tooltip("Reload file")
              .on_mouse_down("left", stop)
              .on_click((_e, cx) => this.load(cx))
              .child("↻")
          )
          .when(Boolean(p.overlay || p.pane), (el) =>
            el.child(
              div()
                .id("fp-close")
                .size(22)
                .flex()
                .items_center()
                .justify_center()
                .rounded(5)
                .cursor_pointer()
                .text_color(t.dim)
                .hover((st) => st.bg(t.hover).text_color(t.foreground))
                .tooltip("Close preview")
                .on_mouse_down("left", stop)
                .on_click(() => {
                  if (p.overlay) closeOverlay(p.overlay);
                  else if (p.pane) run("pane.close", { pane: p.pane });
                })
                .child(svg("mods/pane/close.svg").size(12))
            )
          )
      )
      .when(Boolean(this.error), (el) =>
        el.child(div().p(16).text_size(12.5).text_color(t.blocked).child(this.error))
      )
      .when(!this.error && this.text === null, (el) =>
        el.child(div().p(16).text_size(12).text_color(t.dim).child("Loading file…"))
      )
      .when(!this.error && this.text !== null && this.mode === "rendered", (el) =>
        el.child(
          v_flex()
            .flex_1()
            .min_h(0)
            .p(16)
            .child(
              TextView.markdown("fp-md-view", this.text || "*Empty file*")
                .flex_1()
                .w_full()
                .scrollable(true)
                .selectable(true)
            )
        )
      )
      .when(!this.error && this.text !== null && this.mode === "source" && Boolean(this.code), (el) =>
        el.child(
          Editor.new(this.code)
            .font_family(s.font_family ?? "JetBrains Mono")
            .text_size(s.font_size ?? 14)
            .flex_1()
            .min_h(0)
        )
      );
  }
}
