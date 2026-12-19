// Provider usage panel & popover: Anthropic, Gemini (Antigravity), OpenCode Go,
// xAI, DeepInfra, and DeepSeek.
// Supports both compact sidebar mode (for github-usage) and rich popover mode
// (props: { mode: "popover" }) for the Studio layout.

import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { theme, window, props, shared, setShared, closeOverlay, checking } from "herdr";
import { fetchAllUsage, toneOf, pct } from "./sources.js";

const REFRESH = 120000;
const TICK = 30000;

function progressBar(p, color, t) {
  const filled = Math.max(2, Math.min(100, Math.round(p ?? 0)));
  const rem = 100 - filled;
  return h_flex()
    .h(4)
    .w_full()
    .rounded(2)
    .bg(t.raised)
    .child(div().h(4).flex_grow(filled).rounded(2).bg(color))
    .when(rem > 0, (el) => el.child(div().h(4).flex_grow(rem)));
}

export default class ProviderUsage extends View {
  init(_props, cx) {
    this.keys = new Map();
    this.cache = {};
    const cached = shared("usage.summary");
    this.providers = cached?.providers ?? [];
    this.error = cached?.error ?? null;
    this.updated = cached?.updated ?? 0;
    this.busy = false;
    if (checking()) return;
    // Refresh if stale (>30s in popover, or empty)
    if (!this.providers.length || Date.now() - this.updated > 30000) {
      this.refresh(cx);
    }
    cx.timer.every(TICK, (cx) => {
      if (window()?.active && Date.now() - this.updated >= REFRESH) this.refresh(cx);
    });
  }

  refresh(cx) {
    if (this.busy) return;
    this.busy = true;
    cx.notify();
    cx.spawn(async (cx) => {
      const res = await fetchAllUsage(cx, this.keys, this.cache);
      this.cache = res.cache;
      this.providers = res.providers;
      this.error = res.error;
      this.updated = res.updated;
      this.busy = false;
      setShared("usage.summary", {
        providers: this.providers,
        error: this.error,
        updated: this.updated,
      });
      cx.notify();
    });
  }

  compactRow(entry, t) {
    const tone = t[toneOf(entry.pct, entry.exhausted)];
    return v_flex()
      .id(`usage-${entry.id}`)
      .gap(2)
      .px(10)
      .py(3)
      .rounded(6)
      .hover((s) => s.bg(t.hover))
      .tooltip(entry.tooltip)
      .child(
        h_flex()
          .gap(7)
          .items_center()
          .child(div().size(5).rounded_full().bg(tone))
          .child(div().flex_1().truncate().text_size(11.5).text_color(t.foreground).child(entry.name))
          .child(div().text_size(11.5).font_semibold().text_color(tone).child(entry.value))
      )
      .child(div().pl(12).text_size(10).text_color(t.dim).truncate().child(entry.detail));
  }

  popoverCard(entry, t) {
    const tone = t[toneOf(entry.pct, entry.exhausted)];
    return v_flex()
      .id(`usage-card-${entry.id}`)
      .gap(5)
      .px(11)
      .py(8)
      .rounded(8)
      .bg(t.surface)
      .border(1)
      .border_color(t.border)
      .tooltip(entry.tooltip)
      .child(
        h_flex()
          .gap(8)
          .items_center()
          .child(div().size(6).rounded_full().bg(tone))
          .child(div().flex_1().truncate().text_size(12.5).font_medium().text_color(t.foreground).child(entry.name))
          .when(Boolean(entry.reset), (el) =>
            el.child(div().text_size(10.5).text_color(t.dim).child(`↻ ${entry.reset}`))
          )
          .child(div().text_size(12.5).font_semibold().text_color(tone).child(entry.value))
      )
      .when(entry.pct != null, (el) => el.child(progressBar(entry.pct, tone, t)))
      .child(div().text_size(10.5).text_color(t.muted).truncate().child(entry.detail));
  }

  render(cx) {
    const t = theme();
    const p = props() ?? {};
    const isPopover = p.mode === "popover";
    const latest = shared("usage.summary");
    const providers = latest?.updated > this.updated ? latest.providers : this.providers;
    const updatedAt = Math.max(this.updated, latest?.updated ?? 0);
    const updated = updatedAt
      ? Date.now() - updatedAt < 60000
        ? "just now"
        : `${Math.round((Date.now() - updatedAt) / 60000)}m ago`
      : "";

    if (isPopover) {
      const popH = Math.min(480, 68 + Math.max(1, providers.length) * 68 + (this.error ? 22 : 0));
      return v_flex()
        .id("provider-usage-popover")
        .w_full()
        .h(popH)
        .min_h(0)
        .bg(t.popover)
        .p(12)
        .gap(8)
        .child(
          h_flex()
            .gap(8)
            .items_center()
            .child(div().flex_1().text_size(12.5).font_semibold().text_color(t.foreground).child("Provider Usage"))
            .when(Boolean(updated) && !this.busy, (el) =>
              el.child(div().text_size(10.5).text_color(t.dim).child(updated))
            )
            .child(
              div()
                .id("usage-pop-refresh")
                .size(22)
                .flex()
                .items_center()
                .justify_center()
                .rounded(5)
                .cursor_pointer()
                .text_color(t.muted)
                .hover((s) => s.bg(t.hover).text_color(t.foreground))
                .tooltip("Refresh usage")
                .on_click((_e, cx) => this.refresh(cx))
                .child(this.busy ? svg("mods/workspace-chrome/spinner.svg").size(12).spin(900) : "↻")
            )
            .when(Boolean(p.overlay), (el) =>
              el.child(
                div()
                  .id("usage-pop-close")
                  .size(22)
                  .flex()
                  .items_center()
                  .justify_center()
                  .rounded(5)
                  .cursor_pointer()
                  .text_color(t.dim)
                  .hover((s) => s.bg(t.hover).text_color(t.foreground))
                  .on_click(() => closeOverlay(p.overlay))
                  .child(svg("mods/pane/close.svg").size(12))
              )
            )
        )
        .child(
          v_flex()
            .id("usage-pop-list")
            .flex_1()
            .min_h(0)
            .overflow_y_scrollbar()
            .gap(6)
            .children(providers.map((entry) => this.popoverCard(entry, t)))
            .when(providers.length === 0 && !this.busy, (el) =>
              el.child(div().py(14).text_center().text_size(11.5).text_color(t.dim).child("No provider usage available"))
            )
            .when(Boolean(this.error), (el) =>
              el.child(div().pt(4).text_size(10).text_color(t.blocked).truncate().tooltip(this.error).child(this.error))
            )
        );
    }

    return v_flex()
      .id("provider-usage")
      .size_full()
      .bg(t.chrome)
      .border_b(1)
      .border_color(t.border)
      .child(
        h_flex()
          .px(10)
          .pt(8)
          .pb(3)
          .gap(6)
          .items_center()
          .child(div().flex_1().text_size(10.5).font_semibold().text_color(t.muted).child("PROVIDER USAGE"))
          .when(Boolean(updated) && !this.busy, (el) => el.child(div().text_size(9.5).text_color(t.dim).child(updated)))
          .child(
            div()
              .id("usage-refresh")
              .size(18)
              .flex_none()
              .flex()
              .items_center()
              .justify_center()
              .rounded(4)
              .cursor_pointer()
              .text_color(t.dim)
              .hover((s) => s.bg(t.hover).text_color(t.foreground))
              .tooltip("Refresh provider usage")
              .on_click((_e, cx) => this.refresh(cx))
              .child(this.busy ? svg("mods/workspace-chrome/spinner.svg").size(12).spin(900) : "↻")
          )
      )
      .child(
        v_flex()
          .flex_1()
          .overflow_y_scrollbar()
          .py(2)
          .child(v_flex().children(providers.map((entry) => this.compactRow(entry, t))))
          .when(providers.length === 0 && !this.busy, (el) =>
            el.child(div().px(10).py(6).text_size(10.5).text_color(t.dim).child("No provider credentials found"))
          )
          .when(Boolean(this.error), (el) =>
            el.child(div().px(10).py(4).text_size(9.5).text_color(t.blocked).truncate().tooltip(this.error).child(this.error))
          )
      );
  }
}
