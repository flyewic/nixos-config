// Fleet & System Monitor: real-time telemetry for desktop and remote machines.
import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { exec, hc, machines, theme, run, window, setShared, shared } from "herdr";

const TICK = 3000;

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
  const memPct = memTotal > 0 ? Math.round((memUsed / memTotal) * 100) : 0;
  const memUsedGiB = (memUsed / (1024 * 1024)).toFixed(1);
  const memTotalGiB = (memTotal / (1024 * 1024)).toFixed(1);

  return { cpu, memPct, memUsedGiB, memTotalGiB, load };
}

function calcCpu(prev, curr) {
  if (!prev || !curr) return 0;
  const dTotal = curr.total - prev.total;
  const dIdle = curr.idle - prev.idle;
  if (dTotal <= 0) return 0;
  const busy = Math.max(0, dTotal - dIdle);
  return Math.min(100, Math.max(0, Math.round((busy / dTotal) * 100)));
}

function bar(pct, color, t) {
  const p = Math.max(1, Math.min(100, Math.round(pct || 0)));
  const rem = 100 - p;
  return h_flex()
    .h(5)
    .w_full()
    .rounded(2.5)
    .bg(t.raised)
    .child(div().h(5).flex_grow(p).rounded(2.5).bg(color))
    .when(rem > 0, (el) => el.child(div().h(5).flex_grow(rem)));
}

export default class Fleet extends View {
  init(_props, cx) {
    this.localPrev = null;
    this.remotePrev = new Map();
    this.busy = false;
    this.data = shared("fleet.metrics") ?? {
      local: null,
      remotes: {},
      updated: 0,
    };

    this.refresh(cx);
    cx.timer.every(TICK, (cx) => {
      if (window()?.active) this.refresh(cx);
    });
  }

  async fetchLocal() {
    try {
      const [procRes, gpuRes] = await Promise.allSettled([
        exec("sh", ["-c", "head -n 1 /proc/stat; grep -E 'MemTotal|MemAvailable' /proc/meminfo; uptime"]),
        exec("nvidia-smi", [
          "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu",
          "--format=csv,noheader,nounits",
        ]),
      ]);

      let parsed = null;
      if (procRes.status === "fulfilled" && procRes.value?.stdout) {
        const raw = parseProc(procRes.value.stdout);
        const cpuPct = this.localPrev ? calcCpu(this.localPrev, raw.cpu) : Math.min(100, Math.round(parseFloat(raw.load) * 12 || 15));
        this.localPrev = raw.cpu;
        parsed = {
          name: "Desktop",
          host: "CachyOS",
          cpuPct,
          memPct: raw.memPct,
          memUsed: raw.memUsedGiB,
          memTotal: raw.memTotalGiB,
          load: raw.load,
        };
      }

      let gpu = null;
      if (gpuRes.status === "fulfilled" && gpuRes.value?.stdout) {
        const parts = gpuRes.value.stdout.trim().split(",").map((s) => s.trim());
        if (parts.length >= 3) {
          const util = parseInt(parts[0], 10) || 0;
          const usedMiB = parseInt(parts[1], 10) || 0;
          const totalMiB = parseInt(parts[2], 10) || 0;
          const temp = parts[3] ? `${parts[3]}°C` : "";
          const usedGiB = (usedMiB / 1024).toFixed(1);
          const totalGiB = (totalMiB / 1024).toFixed(1);
          gpu = {
            name: "RTX 4080 SUPER",
            util,
            usedGiB,
            totalGiB,
            temp,
          };
        }
      }

      return parsed ? { ...parsed, gpu } : null;
    } catch {
      return null;
    }
  }

  async fetchRemote(m) {
    const start = Date.now();
    try {
      const r = await exec("sh", ["-c", "head -n 1 /proc/stat; grep -E 'MemTotal|MemAvailable' /proc/meminfo; uptime"], {
        on: m.name,
      });
      const latency = Date.now() - start;
      if (r?.stdout) {
        const raw = parseProc(r.stdout);
        const prev = this.remotePrev.get(m.name);
        const cpuPct = prev ? calcCpu(prev, raw.cpu) : Math.min(100, Math.round(parseFloat(raw.load) * 25 || 20));
        this.remotePrev.set(m.name, raw.cpu);
        return {
          name: m.name,
          host: m.host ?? m.name,
          latency: `${latency}ms`,
          state: "connected",
          cpuPct,
          memPct: raw.memPct,
          memUsed: raw.memUsedGiB,
          memTotal: raw.memTotalGiB,
          load: raw.load,
        };
      }
    } catch (err) {
      return {
        name: m.name,
        host: m.host ?? m.name,
        state: "unreachable",
        error: String(err?.message ?? err),
      };
    }
    return null;
  }

  refresh(cx) {
    if (this.busy) return;
    this.busy = true;

    cx.spawn(async (cx) => {
      try {
        let machineList = [];
        try {
          const ls = await hc(["machine", "ls", "--json"]);
          if (ls.code === 0) {
            machineList = (JSON.parse(ls.stdout).machines ?? []).filter((m) => !m.temporary);
          }
        } catch {}

        const [localStats, ...remoteStats] = await Promise.all([
          this.fetchLocal(),
          ...machineList.map((m) => this.fetchRemote(m)),
        ]);

        const remotes = {};
        for (const rem of remoteStats) {
          if (rem?.name) remotes[rem.name] = rem;
        }

        this.data = {
          local: localStats,
          remotes,
          updated: Date.now(),
        };

        setShared("fleet.metrics", this.data);
      } finally {
        this.busy = false;
        cx.notify();
      }
    });
  }

  metricRow(label, value, pct, color, t) {
    return v_flex()
      .gap(3)
      .child(
        h_flex()
          .justify_between()
          .items_center()
          .text_size(11)
          .child(div().text_color(t.muted).child(label))
          .child(div().font_semibold().text_color(t.foreground).child(value))
      )
      .child(bar(pct, color, t));
  }

  renderLocal(t) {
    const loc = this.data.local;
    if (!loc) {
      return div().px(10).py(8).text_size(11).text_color(t.dim).child("Sampling desktop telemetry…");
    }

    return v_flex()
      .gap(8)
      .p(10)
      .rounded(8)
      .bg(t.surface)
      .border(1)
      .border_color(t.border)
      .child(
        h_flex()
          .items_center()
          .justify_between()
          .child(
            h_flex()
              .gap(6)
              .items_center()
              .child(svg("mods/workspace-chrome/monitor.svg").size(14).text_color(t.accent))
              .child(div().font_semibold().text_size(12).text_color(t.foreground).child("Desktop"))
          )
          .child(div().text_size(10).text_color(t.dim).child(loc.load ? `load ${loc.load.split(",")[0]}` : "Ryzen 7"))
      )
      .child(this.metricRow("CPU", `${loc.cpuPct}%`, loc.cpuPct, t.accent, t))
      .child(this.metricRow("RAM", `${loc.memUsed} / ${loc.memTotal} GiB`, loc.memPct, t.ansi4 ?? t.accent, t))
      .when(Boolean(loc.gpu), (el) =>
        el.child(
          this.metricRow(
            `GPU · ${loc.gpu.name}`,
            `${loc.gpu.util}% (${loc.gpu.usedGiB} / ${loc.gpu.totalGiB} GiB${loc.gpu.temp ? ` · ${loc.gpu.temp}` : ""})`,
            loc.gpu.util,
            t.ansi2 ?? t.accent,
            t
          )
        )
      );
  }

  renderRemote(rem, t) {
    const isOk = rem.state === "connected";
    return v_flex()
      .gap(8)
      .p(10)
      .rounded(8)
      .bg(t.surface)
      .border(1)
      .border_color(t.border)
      .child(
        h_flex()
          .items_center()
          .justify_between()
          .child(
            h_flex()
              .gap(6)
              .items_center()
              .child(svg("mods/workspace-chrome/server.svg").size(14).text_color(isOk ? t.ansi2 ?? t.accent : t.dim))
              .child(div().font_semibold().text_size(12).text_color(t.foreground).child(rem.host || rem.name))
          )
          .child(
            h_flex()
              .gap(6)
              .items_center()
              .child(div().size(6).rounded_full().bg(isOk ? t.done ?? t.accent : t.blocked ?? t.dim))
              .child(div().text_size(10).text_color(t.dim).child(rem.latency ?? rem.state))
          )
      )
      .when(isOk, (el) =>
        el
          .child(this.metricRow("CPU", `${rem.cpuPct}%`, rem.cpuPct, t.accent, t))
          .child(this.metricRow("RAM", `${rem.memUsed} / ${rem.memTotal} GiB`, rem.memPct, t.ansi4 ?? t.accent, t))
          .child(
            h_flex()
              .justify_between()
              .items_center()
              .pt(2)
              .child(div().text_size(10).text_color(t.dim).child(rem.load ? `Load: ${rem.load}` : ""))
              .child(
                h_flex()
                  .id(`open-tab-${rem.name}`)
                  .px(7)
                  .py(3)
                  .gap(4)
                  .rounded(4)
                  .bg(t.raised)
                  .hover((s) => s.bg(t.hover))
                  .on_click(() => run("tab.new", { machine: rem.name }))
                  .child(svg("mods/workspace-chrome/plus.svg").size(11).text_color(t.muted))
                  .child(div().text_size(10.5).text_color(t.foreground).child("New Tab"))
              )
          )
      )
      .when(!isOk, (el) =>
        el.child(div().text_size(11).text_color(t.dim).child(rem.error || "Host offline or unreachable"))
      );
  }

  render(cx) {
    const t = theme();
    const remotes = Object.values(this.data.remotes ?? {});

    return v_flex()
      .size_full()
      .p(10)
      .gap(10)
      .bg(t.chrome)
      .child(
        h_flex()
          .items_center()
          .justify_between()
          .pb(2)
          .child(
            h_flex()
              .gap(6)
              .items_center()
              .child(div().font_semibold().text_size(11.5).text_color(t.muted).child("FLEET & SYSTEM MONITOR"))
          )
          .child(
            h_flex()
              .id("fleet-refresh")
              .px(6)
              .py(2)
              .rounded(4)
              .hover((s) => s.bg(t.hover))
              .on_click(() => this.refresh(cx))
              .child(div().text_size(10).text_color(t.dim).child(this.busy ? "Sampling…" : "Refresh"))
          )
      )
      .child(
        v_flex()
          .flex_1()
          .gap(10)
          .overflow_y_scrollbar()
          .child(this.renderLocal(t))
          .children(remotes.map((rem) => this.renderRemote(rem, t)))
      );
  }
}
