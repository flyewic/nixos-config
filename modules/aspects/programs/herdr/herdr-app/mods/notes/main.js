// Notes: scratchpad and project notebook with auto-save and markdown preview.
import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex, Textarea, TextareaState, TextView } from "gpui-base";
import { spaces, theme, run, exec, window, appHome, readTextFile } from "herdr";
import * as fs from "fs/promises";

const NOTES_DIR = `${appHome()}/data/notes`;

function sanitize(name) {
  return (name || "default").replace(/[^a-zA-Z0-9._-]/g, "_").toLowerCase();
}

export default class Notes extends View {
  init(_props, cx) {
    this.scope = "project"; // "project" | "global"
    this.mode = "edit"; // "edit" | "preview"
    this.saveStatus = "Saved";
    this.currentSpaceName = this.getActiveSpaceName();
    this.cache = new Map();
    this.saveTimer = null;

    const initialText = this.readFromStorage(this.getCurrentKey()) || "";
    this.cache.set(this.getCurrentKey(), initialText);

    this.textarea = TextareaState.new({
      placeholder: "Jot down ideas, commands, tasks, or snippets…",
      value: initialText,
    });
    this.textarea.set_soft_wrap(true);

    this.textarea.on("change", (_e, cx) => {
      const text = this.textarea.value();
      this.cache.set(this.getCurrentKey(), text);
      this.saveStatus = "Typing…";
      cx.notify();
      this.scheduleSave(cx);
    });

    this.loadFromFile(this.getCurrentKey(), cx);
  }

  getActiveSpaceName() {
    const sp = spaces().find((s) => s.active);
    return sp?.name || "default";
  }

  getCurrentKey() {
    return this.scope === "global" ? "global" : sanitize(this.getActiveSpaceName());
  }

  readFromStorage(key) {
    try {
      return localStorage.getItem(`herdr.notes.${key}`) ?? "";
    } catch {
      return "";
    }
  }

  writeToStorage(key, text) {
    try {
      localStorage.setItem(`herdr.notes.${key}`, text);
    } catch {}
  }

  async loadFromFile(key, cx) {
    try {
      const filePath = `${NOTES_DIR}/${key}.md`;
      const content = await readTextFile(filePath);
      if (typeof content === "string") {
        this.cache.set(key, content);
        this.writeToStorage(key, content);
        if (this.getCurrentKey() === key) {
          this.textarea.set_value(content);
          this.saveStatus = "Saved";
          cx.notify();
        }
      }
    } catch {}
  }

  scheduleSave(cx) {
    if (this.saveTimer) cx.timer.cancel(this.saveTimer);
    this.saveTimer = cx.timer.after(600, (cx) => {
      this.persistCurrent(cx);
    });
  }

  async persistCurrent(cx) {
    const key = this.getCurrentKey();
    const text = this.cache.get(key) || "";
    this.writeToStorage(key, text);

    try {
      await fs.writeFile(`${NOTES_DIR}/${key}.md`, text, "utf8");
      this.saveStatus = "Saved";
    } catch {
      this.saveStatus = "Saved (local)";
    }
    cx.notify();
  }

  switchScope(scope, cx) {
    if (this.scope === scope) return;
    this.persistCurrent(cx);
    this.scope = scope;
    const key = this.getCurrentKey();
    let text = this.cache.get(key);
    if (text === undefined) {
      text = this.readFromStorage(key) || "";
      this.cache.set(key, text);
      this.loadFromFile(key, cx);
    }
    this.textarea.set_value(text);
    this.saveStatus = "Saved";
    cx.notify();
  }

  insertSnippet(snippet, cx) {
    const current = this.textarea.value() || "";
    const updated = current ? `${current}\n${snippet}` : snippet;
    this.textarea.set_value(updated);
    this.cache.set(this.getCurrentKey(), updated);
    this.saveStatus = "Typing…";
    cx.notify();
    this.scheduleSave(cx);
  }

  copyToClipboard(cx) {
    const text = this.textarea.value() || "";
    if (!text) return;
    exec("sh", ["-c", "wl-copy 2>/dev/null || xclip -selection clipboard 2>/dev/null", text]);
    this.saveStatus = "Copied!";
    cx.notify();
    cx.timer.after(1500, (cx) => {
      this.saveStatus = "Saved";
      cx.notify();
    });
  }

  clearNotes(cx) {
    this.textarea.set_value("");
    this.cache.set(this.getCurrentKey(), "");
    this.persistCurrent(cx);
  }

  renderHeader(t, cx) {
    const spaceName = this.getActiveSpaceName();
    const isGlobal = this.scope === "global";

    const scopeButton = (label, active, onClick) =>
      h_flex()
        .id(`btn-scope-${label.toLowerCase()}`)
        .px(8)
        .py(3)
        .rounded(4)
        .items_center()
        .bg(active ? t.selected : t.raised)
        .text_color(active ? t.foreground : t.muted)
        .hover((s) => s.bg(t.hover))
        .on_click(onClick)
        .child(div().text_size(11).font_semibold().child(label));

    return v_flex()
      .gap(8)
      .pb(8)
      .border_b(1)
      .border_color(t.border)
      .child(
        h_flex()
          .justify_between()
          .items_center()
          .child(
            h_flex()
              .gap(6)
              .items_center()
              .child(svg("mods/files/file.svg").size(14).text_color(t.accent))
              .child(div().font_semibold().text_size(12).text_color(t.foreground).child("SCRATCHPAD & NOTES"))
          )
          .child(div().text_size(10.5).text_color(t.dim).child(this.saveStatus))
      )
      .child(
        h_flex()
          .justify_between()
          .items_center()
          .child(
            h_flex()
              .gap(6)
              .child(scopeButton(spaceName, !isGlobal, () => this.switchScope("project", cx)))
              .child(scopeButton("Global", isGlobal, () => this.switchScope("global", cx)))
          )
          .child(
            h_flex()
              .gap(4)
              .items_center()
              // Preview toggle
              .child(
                h_flex()
                  .id("btn-toggle-preview")
                  .px(6)
                  .py(2)
                  .rounded(4)
                  .bg(this.mode === "preview" ? t.selected : t.raised)
                  .hover((s) => s.bg(t.hover))
                  .on_click(() => {
                    this.mode = this.mode === "edit" ? "preview" : "edit";
                    cx.notify();
                  })
                  .child(
                    div()
                      .text_size(10.5)
                      .text_color(this.mode === "preview" ? t.foreground : t.muted)
                      .child(this.mode === "preview" ? "Edit" : "Preview")
                  )
              )
              // Insert timestamp
              .child(
                h_flex()
                  .id("btn-time")
                  .px(6)
                  .py(2)
                  .rounded(4)
                  .bg(t.raised)
                  .hover((s) => s.bg(t.hover))
                  .on_click(() => {
                    const time = new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
                    this.insertSnippet(`\n### ${time}`, cx);
                  })
                  .child(div().text_size(10.5).text_color(t.muted).child("+Time"))
              )
              // Copy button
              .child(
                h_flex()
                  .id("btn-copy")
                  .px(6)
                  .py(2)
                  .rounded(4)
                  .bg(t.raised)
                  .hover((s) => s.bg(t.hover))
                  .on_click(() => this.copyToClipboard(cx))
                  .child(div().text_size(10.5).text_color(t.muted).child("Copy"))
              )
          )
      );
  }

  render(cx) {
    const t = theme();
    // Auto-detect space switch
    const activeSpace = this.getActiveSpaceName();
    if (this.scope === "project" && activeSpace !== this.currentSpaceName) {
      this.currentSpaceName = activeSpace;
      const key = sanitize(activeSpace);
      let text = this.cache.get(key);
      if (text === undefined) {
        text = this.readFromStorage(key) || "";
        this.cache.set(key, text);
        this.loadFromFile(key, cx);
      }
      this.textarea.set_value(text);
    }

    const currentText = this.textarea.value() || "";
    const charCount = currentText.length;
    const wordCount = currentText ? currentText.trim().split(/\s+/).length : 0;

    return v_flex()
      .size_full()
      .p(10)
      .gap(8)
      .bg(t.chrome)
      .child(this.renderHeader(t, cx))
      .child(
        v_flex()
          .flex_1()
          .w_full()
          .bg(t.surface)
          .rounded(6)
          .border(1)
          .border_color(t.border)
          .p(8)
          .when(this.mode === "edit", (el) =>
            el.child(
              Textarea.new(this.textarea)
                .flex_1()
                .w_full()
                .text_size(12)
                .text_color(t.foreground)
            )
          )
          .when(this.mode === "preview", (el) =>
            el.child(
              TextView.markdown("notes-preview", currentText || "*No notes yet. Switch to Edit to write.*")
                .flex_1()
                .w_full()
                .scrollable(true)
                .selectable(true)
            )
          )
      )
      .child(
        h_flex()
          .justify_between()
          .items_center()
          .px(4)
          .text_size(10)
          .text_color(t.dim)
          .child(div().child(`${wordCount} words · ${charCount} chars`))
          .child(
            h_flex()
              .id("btn-clear")
              .cursor_pointer()
              .hover((s) => s.text_color(t.blocked ?? t.accent))
              .on_click(() => this.clearNotes(cx))
              .child(div().child("Clear note"))
          )
      );
  }
}
