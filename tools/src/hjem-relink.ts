import {
  chmodSync,
  existsSync,
  mkdirSync,
  readFileSync,
  renameSync,
  rmSync,
  statSync,
  writeFileSync,
} from "node:fs";
import { userInfo } from "node:os";
import { join } from "node:path";
import { argv, env, exit } from "node:process";
import type { HjemFileEntry, HjemManifest } from "./types.ts";

export interface RelinkHook {
  readonly name: string;
  readonly patterns: readonly string[];
  readonly command: string;
}

export interface RelinkConfig {
  readonly user: string;
  readonly manifest: string;
  readonly hjemCli: string;
  readonly hjemPrefix: string;
  readonly hooks: readonly RelinkHook[];
}

function canonicalizeEntry(entry: HjemFileEntry): string {
  const keys = Object.keys(entry).sort();
  const ordered: Record<string, unknown> = {};
  for (const k of keys) {
    ordered[k] = (entry as unknown as Record<string, unknown>)[k];
  }
  return JSON.stringify(ordered);
}

export function isValidManifest(value: unknown): value is HjemManifest {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }
  const files = (value as Record<string, unknown>)["files"];
  return files === undefined || Array.isArray(files);
}

export function readValidManifest(path: string): HjemManifest | null {
  try {
    const parsed: unknown = JSON.parse(readFileSync(path, "utf-8"));
    if (!isValidManifest(parsed)) return null;
    return { version: parsed.version ?? 3, files: parsed.files ?? [] };
  } catch {
    return null;
  }
}

export function mergeManifests(relinkManifest: HjemManifest, sysManifest: HjemManifest): HjemManifest {
  const merged = new Map<string, HjemFileEntry>();
  for (const f of relinkManifest.files) merged.set(f.target, f);
  for (const f of sysManifest.files) merged.set(f.target, f);
  return {
    ...sysManifest,
    files: [...merged.values()],
  };
}

export function diffChangedTargets(oldManifest: HjemManifest | null, newManifest: HjemManifest): string[] {
  if (!oldManifest) {
    return newManifest.files.map((f) => f.target).sort();
  }
  const oldMap = new Map<string, HjemFileEntry>();
  for (const f of oldManifest.files) oldMap.set(f.target, f);
  const newMap = new Map<string, HjemFileEntry>();
  for (const f of newManifest.files) newMap.set(f.target, f);

  const keys = new Set<string>([...oldMap.keys(), ...newMap.keys()]);
  const changed: string[] = [];
  for (const key of keys) {
    const o = oldMap.get(key);
    const n = newMap.get(key);
    if (!o || !n || canonicalizeEntry(o) !== canonicalizeEntry(n)) {
      changed.push(key);
    }
  }
  return changed.sort();
}

export function matchShellGlob(pattern: string, value: string): boolean {
  let re = "^";
  for (const ch of pattern) {
    if (ch === "*") re += ".*";
    else if (ch === "?") re += ".";
    else if (/[.+^${}()|[\]\\]/.test(ch)) re += `\\${ch}`;
    else re += ch;
  }
  re += "$";
  return new RegExp(re).test(value);
}

export function selectHooksToRun(
  hooks: readonly RelinkHook[],
  changedTargets: readonly string[],
  forceReload: boolean,
): RelinkHook[] {
  if (forceReload) return [...hooks];
  if (changedTargets.length === 0) return [];
  return hooks.filter((hook) =>
    changedTargets.some((target) => hook.patterns.some((pat) => matchShellGlob(pat, target))),
  );
}

function writeAtomic(dest: string, content: string): void {
  const tmp = `${dest}.tmp.${Date.now()}`;
  writeFileSync(tmp, content, { mode: 0o644 });
  chmodSync(tmp, 0o644);
  renameSync(tmp, dest);
}

function main(): void {
  let configPath: string | null = null;
  let forceReload = false;
  let showHelp = false;

  const args = argv.slice(2);
  for (let i = 0; i < args.length; i++) {
    const arg = args[i]!;
    if (arg === "--config") {
      configPath = args[i + 1] ?? null;
      i += 1;
    } else if (arg === "--reload") {
      forceReload = true;
    } else if (arg === "-h" || arg === "--help") {
      showHelp = true;
    } else {
      console.error(`hjem-relink: unknown argument: ${arg}`);
      exit(2);
    }
  }

  if (!configPath) {
    console.error("hjem-relink: missing --config <path>");
    exit(2);
  }

  const cfg = JSON.parse(readFileSync(configPath, "utf-8")) as RelinkConfig;

  if (showHelp) {
    console.log("Usage: hjem-relink [--reload]");
    console.log(`Relink Hjem user files for ${cfg.user} and reload affected desktop services.`);
    exit(0);
  }

  const currentUser = userInfo().username;
  if (currentUser !== cfg.user) {
    console.error(`hjem-relink: must be run as ${cfg.user}`);
    exit(1);
  }

  const home = env["HOME"] ?? userInfo().homedir;
  const stateDir = join(env["XDG_STATE_HOME"] || join(home, ".local", "state"), "hjem");
  const stateFile = join(stateDir, "relink-manifest.json");
  const sysState = `/var/lib/hjem/manifest-${cfg.user}.json`;

  mkdirSync(stateDir, { recursive: true });

  let stateManifest = readValidManifest(stateFile);
  if (existsSync(stateFile) && !stateManifest) {
    rmSync(stateFile, { force: true });
  }

  const sysManifest = readValidManifest(sysState);
  if (sysManifest) {
    if (!stateManifest) {
      writeAtomic(stateFile, JSON.stringify(sysManifest));
      stateManifest = sysManifest;
    } else if (statSync(sysState).mtimeMs > statSync(stateFile).mtimeMs) {
      const merged = mergeManifests(stateManifest, sysManifest);
      writeAtomic(stateFile, JSON.stringify(merged));
      stateManifest = merged;
    }
  }

  const newManifest = readValidManifest(cfg.manifest);
  if (!newManifest) {
    console.error(`hjem-relink: invalid manifest at ${cfg.manifest}`);
    exit(1);
  }

  const changed = diffChangedTargets(stateManifest, newManifest);
  if (changed.length === 0) {
    console.log("hjem-relink: no config file changes");
  } else {
    console.log("hjem-relink: updating:");
    for (const target of changed) {
      console.log(`  ${target}`);
    }
  }

  const activate = Bun.spawnSync({
    cmd: [cfg.hjemCli, "activate", "--manifest", cfg.manifest, "--state", stateFile, "--prefix", cfg.hjemPrefix],
    stdout: "inherit",
    stderr: "inherit",
    stdin: "inherit",
  });
  if (!activate.success) {
    exit(activate.exitCode || 1);
  }

  const hooksToRun = selectHooksToRun(cfg.hooks, changed, forceReload);
  for (const hook of hooksToRun) {
    const res = Bun.spawnSync({
      cmd: ["bash", "-euo", "pipefail", "-c", hook.command],
      stdout: "inherit",
      stderr: "inherit",
      stdin: "inherit",
    });
    if (!res.success) {
      console.error(`hjem-relink: hook '${hook.name}' exited with status ${res.exitCode}`);
    }
  }
}

if (import.meta.main) {
  main();
}
