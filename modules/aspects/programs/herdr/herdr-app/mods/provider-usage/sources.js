// Shared usage fetchers for ProviderUsage (sidebar, popover, and bottom dock).
// Pulls:
//   1. `omp usage --json --redact` (Anthropic, OpenCode Go, xAI, etc.)
//   2. Antigravity / Gemini quota from ~/.config/herdr-app/data/gemini-quota.json
//      (written by agy's statusLine hook), with graceful fallback to `omp stats --json`
//   3. Direct DeepInfra and DeepSeek balances via `omp token <id>`
import { exec, readTextFile, appHome } from "herdr";

export const TIMEOUT = 20000;

export const NAMES = {
  anthropic: "Anthropic",
  "google-antigravity": "Gemini",
  "antigravity-cli": "Gemini",
  gemini: "Gemini",
  "google-gemini-cli": "Gemini",
  "opencode-go": "OpenCode Go",
  "xai-oauth": "xAI",
  "github-copilot": "Copilot",
  deepinfra: "DeepInfra",
  deepseek: "DeepSeek",
};

export const ORDER = [
  "anthropic",
  "gemini",
  "google-antigravity",
  "antigravity-cli",
  "opencode-go",
  "xai-oauth",
  "deepinfra",
  "deepseek",
];

const WINDOW_RANK = { "5h": 0, "24h": 1, "7d": 2, "30d": 3 };
const PRIMARY = { anthropic: "5h", "opencode-go": "5h", gemini: "5h", "google-antigravity": "5h" };

export function pretty(id) {
  return NAMES[id] ?? id.replace(/-oauth$/, "").replace(/[-_]+/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());
}

export function windowName(limit) {
  const s = `${limit?.window?.id ?? ""} ${limit?.window?.label ?? ""} ${limit?.id ?? ""} ${limit?.label ?? ""}`.toLowerCase();
  if (/month|30\s*d/.test(s)) return "30d";
  if (/week|1w|7\s*d|7 day/.test(s)) return "7d";
  if (/5\s*h|5 hour/.test(s)) return "5h";
  if (/day|24\s*h/.test(s)) return "24h";
  return limit?.window?.label ?? limit?.window?.id ?? "limit";
}

export function pctOf(amount) {
  if (!amount) return null;
  if (typeof amount.usedFraction === "number") return amount.usedFraction * 100;
  if (typeof amount.used_fraction === "number") return amount.used_fraction * 100;
  if (typeof amount.remainingFraction === "number") return (1 - amount.remainingFraction) * 100;
  if (typeof amount.remaining_fraction === "number") return (1 - amount.remaining_fraction) * 100;
  if (typeof amount.usedPercent === "number") return amount.usedPercent;
  if (typeof amount.used_percent === "number") return amount.used_percent;
  if (typeof amount.remainingPercent === "number") return 100 - amount.remainingPercent;
  if (typeof amount.remaining_percent === "number") return 100 - amount.remaining_percent;
  if (typeof amount.used === "number" && typeof amount.limit === "number" && amount.limit > 0) {
    return (amount.used / amount.limit) * 100;
  }
  return null;
}

export function pct(p) {
  if (p == null || !Number.isFinite(p)) return "—";
  const clamped = Math.max(0, Math.min(100, p));
  return `${clamped < 10 && clamped > 0 ? clamped.toFixed(1) : Math.round(clamped)}%`;
}

export function timeUntil(at) {
  if (!at) return "";
  const ms = typeof at === "string" ? Date.parse(at) : at > 1e12 ? at : at * 1000;
  if (!Number.isFinite(ms)) return "";
  const left = ms - Date.now();
  if (left <= 0) return "now";
  const m = Math.round(left / 60000);
  const d = Math.floor(m / 1440);
  const h = Math.floor((m % 1440) / 60);
  if (d > 0) return `${d}d${h}h`;
  if (h > 0) return `${h}h${m % 60}m`;
  return `${m}m`;
}

export function durationLabel(seconds) {
  if (!Number.isFinite(seconds) || seconds <= 0) return "now";
  const m = Math.round(seconds / 60);
  const d = Math.floor(m / 1440);
  const h = Math.floor((m % 1440) / 60);
  if (d > 0) return `${d}d${h}h`;
  if (h > 0) return `${h}h${m % 60}m`;
  return `${m}m`;
}

export function money(value, currency = "USD") {
  const n = Number(value);
  if (!Number.isFinite(n)) return String(value ?? "—");
  const sign = { USD: "$", EUR: "€", GBP: "£", CNY: "¥" }[currency] ?? `${currency} `;
  const negative = n < 0;
  const [whole, cents] = Math.abs(n).toFixed(2).split(".");
  const grouped = whole.replace(/\B(?=(\d{3})+(?!\d))/g, ",");
  return `${negative ? "-" : ""}${sign}${grouped}.${cents}`;
}

export function toneOf(p, exhausted) {
  if (exhausted || (p != null && p >= 90)) return "blocked";
  if (p != null && p >= 60) return "working";
  return "done";
}

export function within(cx, promise, ms = TIMEOUT) {
  return new Promise((resolve, reject) => {
    cx.timer.after(ms, () => reject(new Error("timed out")));
    promise.then(resolve, reject);
  });
}

function fromReport(report) {
  const worst = new Map();
  for (const limit of report.limits ?? []) {
    const used = pctOf(limit.amount);
    if (used == null) continue;
    const key = windowName(limit);
    const held = worst.get(key);
    const resetAt = limit.window?.resetsAt ?? null;
    if (!held || used > held.pct) worst.set(key, { key, pct: used, reset: resetAt ? timeUntil(resetAt) : "", limit });
  }
  const windows = [...worst.values()].sort((a, b) => (WINDOW_RANK[a.key] ?? 9) - (WINDOW_RANK[b.key] ?? 9));
  const worstWindow = windows.reduce((a, b) => (b.pct > (a?.pct ?? -1) ? b : a), null);
  const preferred = PRIMARY[report.provider];
  const preferredWindow = preferred ? windows.find((w) => w.key === preferred) : null;
  const headline = preferredWindow ?? worstWindow;
  const rest = preferredWindow && windows.length > 1 ? windows.filter((w) => w !== preferredWindow) : windows;
  const exhausted = (report.limits ?? []).some((l) => l.status === "exhausted");
  const seen = new Set();
  const details = [];
  for (const limit of report.limits ?? []) {
    const used = pctOf(limit.amount);
    const reset = limit.window?.resetsAt ? `, resets ${timeUntil(limit.window.resetsAt)}` : "";
    const line = `${limit.label} (${windowName(limit)}): ${pct(used)} used${reset}`;
    if (!seen.has(line)) {
      seen.add(line);
      details.push(line);
    }
  }
  return {
    id: report.provider,
    name: pretty(report.provider),
    pct: headline?.pct ?? null,
    exhausted,
    value: headline ? pct(headline.pct) : "—",
    detail: rest.length ? rest.map((w) => `${w.key} ${pct(w.pct)}`).join(" · ") : "no limits",
    reset: headline?.reset || "",
    windows: windows.map((w) => ({ key: w.key, pct: w.pct, reset: w.reset })),
    tooltip: [pretty(report.provider), ...details].join(" · "),
  };
}

async function usageReports() {
  const run = await exec("omp", ["usage", "--json", "--redact"]);
  if (run.code !== 0) {
    const text = (run.stderr || run.stdout || `omp usage exited ${run.code}`).trim();
    throw new Error(text.split("\n").filter(Boolean).pop() ?? "omp usage failed");
  }
  const parsed = JSON.parse(run.stdout);
  return (parsed.reports ?? []).map(fromReport);
}

// Parse Antigravity CLI statusLine quota snapshots flexibly across payload shapes.
function extractGeminiEntries(snap) {
  const q = snap?.quota;
  if (!q || typeof q !== "object") return [];
  const entries = [];

  const pushObj = (obj, fallbackLabel) => {
    if (!obj || typeof obj !== "object") return;
    const used = pctOf(obj) ?? pctOf(obj.amount);
    if (used == null) return;
    const label = obj.label ?? obj.name ?? obj.model ?? obj.family ?? obj.pool ?? fallbackLabel ?? "Gemini";
    const key = windowName({ window: { id: obj.window ?? obj.windowId ?? obj.period, label: String(label) }, label: String(label) });
    const reset =
      obj.resetsAt || obj.resets_at || obj.resetAt || obj.reset_at
        ? timeUntil(obj.resetsAt ?? obj.resets_at ?? obj.resetAt ?? obj.reset_at)
        : Number.isFinite(obj.reset_in_seconds ?? obj.resetInSeconds)
          ? durationLabel(obj.reset_in_seconds ?? obj.resetInSeconds)
          : "";
    entries.push({ label: String(label), key, pct: Math.max(0, Math.min(100, used)), reset });
  };

  // Direct top-level fraction on quota
  pushObj(q, "Gemini");

  // Arrays of windows / models / pools / limits
  for (const field of ["windows", "models", "pools", "limits", "groups", "buckets"]) {
    const list = q[field];
    if (Array.isArray(list)) {
      for (const item of list) pushObj(item, field);
    } else if (list && typeof list === "object") {
      for (const [k, v] of Object.entries(list)) pushObj(v, k);
    }
  }

  // Named sub-objects directly under quota (e.g. quota.gemini, quota.five_hour, quota.weekly)
  for (const [k, v] of Object.entries(q)) {
    if (v && typeof v === "object" && !Array.isArray(v) && !["windows", "models", "pools", "limits", "groups", "buckets", "amount"].includes(k)) {
      pushObj(v, k);
    }
  }

  return entries;
}

async function geminiAntigravityUsage() {
  const path = `${appHome()}/data/gemini-quota.json`;
  let snap = null;
  try {
    const raw = await readTextFile(path);
    if (raw) snap = JSON.parse(raw);
  } catch {}

  if (snap) {
    const entries = extractGeminiEntries(snap);
    const geminiFirst = entries.filter((e) => !/claude|opus|sonnet|gpt/i.test(e.label));
    const chosen = geminiFirst.length ? geminiFirst : entries;

    if (chosen.length > 0) {
      const byKey = new Map();
      for (const item of chosen) {
        const prev = byKey.get(item.key);
        if (!prev || item.pct > prev.pct) byKey.set(item.key, item);
      }
      const windows = [...byKey.values()].sort((a, b) => (WINDOW_RANK[a.key] ?? 9) - (WINDOW_RANK[b.key] ?? 9));
      const headline = windows.find((w) => w.key === "5h") ?? windows.reduce((a, b) => (b.pct > (a?.pct ?? -1) ? b : a), null);
      const rest = windows.length > 1 ? windows.filter((w) => w !== headline) : windows;
      const creditText = snap.credits != null ? ` · ${typeof snap.credits === "number" ? `${snap.credits} cr` : String(snap.credits)}` : "";
      const detailParts = rest.map((w) => `${w.key} ${pct(w.pct)}${w.reset ? ` (${w.reset})` : ""}`);
      return {
        id: "gemini",
        name: "Gemini",
        pct: headline?.pct ?? null,
        exhausted: (headline?.pct ?? 0) >= 100,
        value: headline ? pct(headline.pct) : "—",
        detail: `${detailParts.join(" · ") || "Antigravity"}${creditText}`,
        reset: headline?.reset || "",
        windows: windows.map((w) => ({ key: w.key, pct: w.pct, reset: w.reset })),
        tooltip: [
          "Gemini (Antigravity Pro)",
          ...chosen.map((e) => `${e.label}: ${pct(e.pct)} used${e.reset ? `, resets ${e.reset}` : ""}`),
        ].join(" · "),
      };
    }

    // Snapshot exists from agy, maybe with credits or context_window only
    const modelName = typeof snap.model === "string" ? snap.model : snap.model?.display_name ?? snap.model?.name ?? snap.model?.id ?? "";
    const creditVal = typeof snap.credits === "number" ? `${snap.credits} cr` : null;
    return {
      id: "gemini",
      name: "Gemini",
      pct: null,
      exhausted: false,
      value: creditVal ?? "Pro",
      detail: modelName ? `${modelName} · agy live` : "Antigravity connected",
      reset: "",
      windows: [],
      tooltip: `Gemini (Antigravity): ${modelName || "connected"} · updated ${new Date(snap.updatedAt).toLocaleTimeString()}`,
    };
  }

  // Fallback before first agy statusLine update: check local omp stats for Gemini models
  try {
    const res = await exec("omp", ["stats", "--json"]);
    if (res.code === 0 && res.stdout) {
      const stats = JSON.parse(res.stdout);
      const models = Array.isArray(stats.byModel) ? stats.byModel : Object.values(stats.models ?? {});
      const gem = models.filter((m) => /gemini/i.test(m?.model ?? m?.name ?? ""));
      const reqs = gem.reduce((sum, m) => sum + (m.requests ?? m.count ?? 0), 0);
      return {
        id: "gemini",
        name: "Gemini",
        pct: null,
        exhausted: false,
        value: "agy",
        detail: reqs > 0 ? `${reqs} reqs · next agy turn syncs quota` : "syncs on next agy turn",
        reset: "",
        windows: [],
        tooltip: "Gemini (Antigravity): statusLine hook installed — quota % populates automatically on your next agy turn",
      };
    }
  } catch {}

  return {
    id: "gemini",
    name: "Gemini",
    pct: null,
    exhausted: false,
    value: "agy",
    detail: "syncs on next agy turn",
    reset: "",
    windows: [],
    tooltip: "Gemini (Antigravity): statusLine hook installed — quota % populates automatically on your next agy turn",
  };
}

async function providerKey(keys, id) {
  if (keys.has(id)) return keys.get(id);
  const run = await exec("omp", ["token", id]);
  const key = run.code === 0 ? run.stdout.trim() : "";
  if (key) keys.set(id, key);
  return key || null;
}

async function authed(keys, id, url) {
  const send = async () => {
    const key = await providerKey(keys, id);
    return key ? fetch(url, { headers: { Authorization: `Bearer ${key}` } }) : null;
  };
  const remembered = keys.has(id);
  let res = await send();
  if (remembered && (res?.status === 401 || res?.status === 403)) {
    keys.delete(id);
    res = await send();
  }
  return res;
}

function failed(id, name, res, what) {
  return { id, name, pct: null, value: `HTTP ${res.status}`, detail: what, reset: "", windows: [], tooltip: `${name}: HTTP ${res.status}` };
}

async function deepinfraUsage(keys) {
  await providerKey(keys, "deepinfra");
  const [usageRes, checkRes] = await Promise.all([
    authed(keys, "deepinfra", "https://api.deepinfra.com/payment/usage?from=current"),
    authed(keys, "deepinfra", "https://api.deepinfra.com/payment/checklist"),
  ]);
  if (!usageRes && !checkRes) return null;
  if (!usageRes?.ok) return failed("deepinfra", "DeepInfra", usageRes, "usage unavailable");
  if (!checkRes?.ok) return failed("deepinfra", "DeepInfra", checkRes, "balance unavailable");

  const [usageData, checkData] = await Promise.all([usageRes.json(), checkRes.json()]);
  const cents = (usageData.months ?? []).reduce((sum, month) => sum + (month.total_cost ?? 0), 0);
  const spent = cents / 100;

  const stripe = typeof checkData.stripe_balance === "number" ? checkData.stripe_balance : 0;
  const recent = typeof checkData.recent === "number" ? checkData.recent : 0;
  const prepaid = -(stripe + recent) || 0;
  const scoped = (checkData.scoped_credits ?? []).reduce((sum, c) => sum + (c.expired ? 0 : (c.remaining_cents ?? 0) / 100), 0);
  const remaining = prepaid + scoped;
  const exhausted = Boolean(checkData.suspended) || (checkData.payment_method ? false : remaining <= 0);

  return {
    id: "deepinfra",
    name: "DeepInfra",
    pct: null,
    exhausted,
    value: money(remaining),
    detail: `${money(spent)} spent this month`,
    reset: "",
    windows: [],
    tooltip: `DeepInfra: ${money(remaining)} remaining · ${money(spent)} spent this month`,
  };
}

async function deepseekUsage(keys) {
  const res = await authed(keys, "deepseek", "https://api.deepseek.com/user/balance");
  if (!res) return null;
  if (!res.ok) return failed("deepseek", "DeepSeek", res, "balance unavailable");
  const data = await res.json();
  const info = (data.balance_infos ?? [])[0];
  const available = Boolean(data.is_available);
  const shown = info ? money(info.total_balance, info.currency) : "—";
  return {
    id: "deepseek",
    name: "DeepSeek",
    pct: null,
    exhausted: !available,
    value: shown,
    detail: available ? "balance" : "no balance",
    reset: "",
    windows: [],
    tooltip: `DeepSeek: ${shown} (${available ? "available" : "not enough balance"})`,
  };
}

export async function fetchAllUsage(cx, keys, prev = {}) {
  const sources = [
    ["omp usage", within(cx, usageReports())],
    ["Gemini", within(cx, geminiAntigravityUsage())],
    ["DeepInfra", within(cx, deepinfraUsage(keys))],
    ["DeepSeek", within(cx, deepseekUsage(keys))],
  ];
  const [reports, gemini, deepinfra, deepseek] = await Promise.allSettled(sources.map(([, p]) => p));

  const next = {
    omp: reports.status === "fulfilled" ? reports.value : prev.omp ?? [],
    gemini: gemini.status === "fulfilled" ? gemini.value : prev.gemini ?? null,
    deepinfra: deepinfra.status === "fulfilled" ? deepinfra.value : prev.deepinfra ?? null,
    deepseek: deepseek.status === "fulfilled" ? deepseek.value : prev.deepseek ?? null,
  };

  const found = new Map();
  // If omp usage already reported google-antigravity or antigravity-cli with real limits, prefer it over fallback.
  const ompHasGemini = next.omp.some((e) => ["google-antigravity", "antigravity-cli", "google-gemini-cli"].includes(e.id) && e.pct != null);
  for (const entry of [...next.omp, ompHasGemini ? null : next.gemini, next.deepinfra, next.deepseek]) {
    if (entry) found.set(entry.id, entry);
  }

  const known = ORDER.filter((id) => found.has(id)).map((id) => found.get(id));
  const rest = [...found.values()].filter((p) => !ORDER.includes(p.id)).sort((a, b) => a.name.localeCompare(b.name));
  const providers = [...known, ...rest];

  const errors = [reports, gemini, deepinfra, deepseek].flatMap((r, i) =>
    r.status === "rejected" ? [`${sources[i][0]}: ${r.reason?.message ?? r.reason}`] : []
  );

  return {
    cache: next,
    providers,
    error: errors.join(" · ") || null,
    updated: Date.now(),
  };
}
