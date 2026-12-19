// Studio Dock: sleek 30px interactive bottom overview bar with clickable pills
// for Agent Triage, Fleet hardware telemetry, and live Provider Usage (including Gemini).
// Also keeps background telemetry fresh while visible so popovers open instantaneously.
import { View, div, svg } from "gpui-kit";
import { h_flex } from "gpui-base";
import {
  spaces,
  agents,
  theme,
  run,
  exec,
  window,
  shared,
  setShared,
  openOverlay,
  checking,
} from "herdr";
import { fetchAllUsage, toneOf } from "./sources.js";

const USAGE_REFRESH = 120000;
const USAGE_TICK = 30000;
const HW_TICK = 5000;

function parseProc(text) {
  const lines = (text ?? "").trim().split("\n");
  let cpu = null;
  let memTotal = 0;
  let memAvail = 0;
  let load = "";
  for (const line of lines) {
    if (line.startsWith("cpu ")) {
      const parts = line.trim().split(/\s+/).slice(1).map(Number);
      const idle = (parts[3] || 0) + (parts[4] || 0);
      const total = parts.reduce((a, b) => a + (Number.isFinite(b) ? b : 0), 0);
      cpu = { idle, total };
    } else if (line.startsWith("MemTotal:")) {
      memTotal = parseInt(line.split(/\s+/)[1], 10) || 0;
    } else if (line.startsWith("MemAvailable:")) {
      memAvail = parseInt(line.split(/\s+/)[1], 10) || 0;
    } else if (line.includes("load average:")) {
      load = line.split("load average:")[1]?.trim() ?? "";
    }
  }
  const memUsed = Math.max(0, memTotal - memAvail);
  return {
    cpu,
    memPct: memTotal > 0 ? Math.round((memUsed / memTotal) * 100) : 0,
    memUsed: (memUsed / (1024 * 1024)).toFixed(1),
    memTotal: (memTotal / (1024 * 1024)).toFixed(1),
    load,
  };
}

function calcCpu(prev, curr) {
  if (!prev || !curr) return 0;
  const dTotal = curr.total - prev.total;
  const dIdle = curr.idle - prev.idle;
  if (dTotal <= 0) return 0;
  return Math.min(100, Math.max(0, Math.round(((dTotal - dIdle) / dTotal) * 100)));
}

export default class StudioDock extends View {
  init(_props, cx) {
    this.keys = new Map();
    this.usageCache = {};
    this.usageBusy = false;
    this.localPrev = null;
    this.hwBusy = false;
    if (checking()) return;

    this.refreshUsage(cx);
    this.maybeRefreshHw(cx);

    cx.timer.every(USAGE_TICK, (cx) => {
      if (!window()?.visible) return;
      const last = shared("usage.summary")?.updated ?? 0;
      if (Date.now() - last >= USAGE_REFRESH) this.refreshUsage(cx);
    });

    cx.timer.every(HW_TICK, (cx) => {
      if (!window()?.visible) return;
      this.maybeRefreshHw(cx);
    });
  }

  refreshUsage(cx) {
    if (this.usageBusy) return;
    this.usageBusy = true;
    cx.spawn(async (cx) => {
      try {
        const res = await fetchAllUsage(cx, this.keys, this.usageCache);
        this.usageCache = res.cache;
        setShared("usage.summary", {
          providers: res.providers,
          error: res.error,
          updated: res.updated,
        });
      } finally {
        this.usageBusy = false;
        cx.notify();
      }
    });
  }

  // Only poll local hardware if the full Fleet panel isn't actively updating it (<8s fresh).
  maybeRefreshHw(cx) {
    if (this.hwBusy) return;
    const prev = shared("fleet.metrics");
    if (prev?.updated && Date.now() - prev.updated < 8000) return;
    this.hwBusy = true;
    cx.spawn(async (cx) => {
      try {
        const [procRes, gpuRes] = await Promise.allSettled([
          exec("sh", ["-c", "head -n 1 /proc/stat; grep -E 'MemTotal|MemAvailable' /proc/meminfo; uptime"]),
          exec("nvidia-smi", [
            "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu",
            "--format=csv,noheader,nounits",
          ]),
        ]);
        let local = prev?.local ? { ...prev.local } : { name: "Desktop", host: "Linux" };
        if (procRes.status === "fulfilled" && procRes.value?.stdout) {
          const raw = parseProc(procRes.value.stdout);
          const cpuPct = this.localPrev ? calcCpu(this.localPrev, raw.cpu) : local.cpuPct ?? 0;
          this.localPrev = raw.cpu;
          local = {
            ...local,
            cpuPct,
            memPct: raw.memPct,
            memUsed: raw.memUsed,
            memTotal: raw.memTotal,
            load: raw.load,
          };
        }
        if (gpuRes.status === "fulfilled" && gpuRes.value?.stdout) {
          const parts = gpuRes.value.stdout.trim().split(",").map((s) => s.trim());
          if (parts.length >= 3) {
            local.gpu = {
              name: local.gpu?.name ?? "GPU",
              util: parseInt(parts[0], 10) || 0,
              usedGiB: ((parseInt(parts[1], 10) || 0) / 1024).toFixed(1),
              totalGiB: ((parseInt(parts[2], 10) || 0) / 1024).toFixed(1),
              temp: parts[3] ? `${parts[3]}°C` : "",
            };
          }
        }
        setShared("fleet.metrics", {
          local,
          remotes: prev?.remotes ?? {},
          updated: Date.now(),
        });
      } finally {
        this.hwBusy = false;
        cx.notify();
      }
    });
  }

  usageSummary(t) {
    const summary = shared("usage.summary");
    const list = summary?.providers ?? [];
    if (!list.length) return { items: [], worstTone: t.dim };

    const pick = (ids) => list.find((p) => ids.includes(p.id));
    const claude = pick(["anthropic"]);
    const gemini = pick(["gemini", "google-antigravity", "antigravity-cli", "google-gemini-cli"]);
    const items = [];
    if (claude) items.push({ short: "Claude", value: claude.value, tone: t[toneOf(claude.pct, claude.exhausted)] });
    if (gemini) items.push({ short: "Gemini", value: gemini.value, tone: t[toneOf(gemini.pct, gemini.exhausted)] });

    // If neither is present, show top 2 providers
    if (!items.length) {
      for (const p of list.slice(0, 2)) {
        items.push({ short: p.name, value: p.value, tone: t[toneOf(p.pct, p.exhausted)] });
      }
    }

    let worst = "done";
    for (const p of list) {
      const k = toneOf(p.pct, p.exhausted);
      if (k === "blocked") worst = "blocked";
      else if (k === "working" && worst !== "blocked") worst = "working";
    }
    return { items, worstTone: t[worst] };
  }

  render() {
    const t = theme();
    const space = spaces().find((s) => s.active);
    const list = agents();
    const blocked = list.filter((a) => a.status === "blocked");
    const working = list.filter((a) => a.status === "working");
    const done = list.filter((a) => a.status === "done");

    const metrics = shared("fleet.metrics");
    const loc = metrics?.local;
    const remotes = Object.values(metrics?.remotes ?? {});
    const firstRemote = remotes[0];
    const usage = this.usageSummary(t);

    const pill = (id, tip, action) =>
      h_flex()
        .id(id)
        .h(22)
        .px(8)
        .gap(6)
        .items_center()
        .rounded(5)
        .cursor_pointer()
        .hover((s) => s.bg(t.hover))
        .tooltip(tip)
        .on_click(action);

    return h_flex()
      .size_full()
      .px(10)
      .gap(6)
      .items_center()
      .bg(t.chrome)
      .border_t(1)
      .border_color(t.border)
      .text_size(11.4)
      // Left: Host + Branch
      .child(
        h_flex()
          .gap(5)
          .px(4)
          .items_center()
          .child(svg(`mods/workspace-chrome/${space?.machine ? "server" : "monitor"}.svg`).size(12).text_color(t.dim))
          .child(div().text_color(t.muted).child(space?.machine ?? "Local"))
      )
      .when(Boolean(space?.branch), (el) =>
        el
          .child(div().text_color(t.border).child("·"))
          .child(
            h_flex()
              .gap(4)
              .items_center()
              .child(svg("mods/workspace-chrome/branch.svg").size(12).text_color(t.dim))
              .child(div().max_w(130).truncate().text_color(t.muted).child(space.branch))
          )
      )
      .child(div().h(12).w(1).mx(2).bg(t.border))
      // Agent Pulse Pill
      .when(blocked.length > 0, (el) =>
        el.child(
          h_flex()
            .id("dock-blocked-jump")
            .h(20)
            .px(7)
            .gap(5)
            .items_center()
            .rounded(5)
            .cursor_pointer()
            .bg(t.blocked + "26")
            .border(1)
            .border_color(t.blocked + "66")
            .hover((s) => s.bg(t.blocked + "3d"))
            .tooltip(`Jump to blocked agent (${blocked[0].address})`)
            .on_click(() => run("agent.focus", { terminal: blocked[0].address }))
            .child(div().size(6).rounded_full().bg(t.blocked).loop("opacity", { from: 0.35, to: 1, period: 900 }))
            .child(div().font_semibold().text_color(t.blocked).child(`${blocked.length} needs you`))
        )
      )
      .child(
        pill("dock-agents", "Open Agent Triage popover", () =>
          openOverlay({ mod: "studio-menus", kind: "popup", width: 350, height: 380, props: { mode: "agents" } })
        )
          .when(working.length > 0, (el) =>
            el
              .child(svg("mods/workspace-chrome/spinner.svg").size(11).text_color(t.working).spin(900))
              .child(div().text_color(t.foreground).child(`${working.length}`))
          )
          .when(done.length > 0, (el) =>
            el
              .child(div().size(6).rounded_full().bg(t.done))
              .child(div().text_color(t.done).child(`${done.length}`))
          )
          .child(div().text_color(t.muted).child(`${list.length} ${list.length === 1 ? "agent" : "agents"}`))
      )
      .child(div().flex_1())
      // Center: Compact Fleet Telemetry Pill
      .child(
        pill("dock-fleet", "Open Fleet monitor popover", () =>
          openOverlay({ mod: "studio-menus", kind: "popup", width: 420, height: 420, props: { mode: "fleet" } })
        )
          .child(div().text_size(10).font_semibold().text_color(t.dim).child("SYS"))
          .child(
            div()
              .font_medium()
              .text_color((loc?.cpuPct ?? 0) > 80 ? t.blocked : t.foreground)
              .child(`${loc?.cpuPct ?? "–"}%`)
          )
          .child(div().text_color(t.dim).child("·"))
          .child(div().text_color(t.muted).child(`${loc?.memUsed ?? "–"}G`))
          .when(Boolean(loc?.gpu), (el) =>
            el
              .child(div().text_color(t.dim).child("·"))
              .child(div().text_color(t.muted).child(`GPU ${loc.gpu.util}%`))
          )
          .when(Boolean(firstRemote), (el) =>
            el
              .child(div().h(10).w(1).mx(2).bg(t.border))
              .child(
                div()
                  .size(6)
                  .rounded_full()
                  .bg(firstRemote.state === "unreachable" ? t.blocked : t.done)
              )
              .child(div().text_color(t.dim).child(firstRemote.host || firstRemote.name))
          )
      )
      .child(div().h(12).w(1).mx(2).bg(t.border))
      // Right: Live Provider Usage Pill (Claude + Gemini + all others on click!)
      .child(
        pill("dock-usage", "Open Provider Usage breakdown (Anthropic, Gemini, OpenCode, xAI, DeepInfra, DeepSeek)", () =>
          openOverlay({ mod: "provider-usage", kind: "popup", width: 350, height: 500, props: { mode: "popover" } })
        )
          .child(div().size(6).rounded_full().bg(usage.worstTone))
          .when(usage.items.length === 0, (el) => el.child(div().text_color(t.dim).child("Usage")))
          .children(
            usage.items.flatMap((item, idx) => {
              const els = [];
              if (idx > 0) els.push(div().text_color(t.dim).child("·"));
              els.push(
                h_flex()
                  .gap(4)
                  .items_center()
                  .child(div().text_color(t.muted).child(item.short))
                  .child(div().font_semibold().text_color(item.tone).child(item.value))
              );
              return els;
            })
          )
      );
  }
}
