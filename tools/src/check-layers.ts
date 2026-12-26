import { readdirSync, readFileSync, realpathSync, statSync } from "node:fs";
import { dirname, join, relative, resolve, sep } from "node:path";
import { env, exit } from "node:process";

const DEF_ASPECT_RE =
  /^\s*den\.aspects\.(?:"([^"]+)"|([A-Za-z0-9_-]+))(?:\.(?:"[^"]+"|[A-Za-z0-9_-]+))*\s*=/;
const DEF_HOST_RE = /^\s*den\.hosts(?:\.|\s*=)/;
const REF_ASPECT_RE = /den\.aspects\.(?:"([^"]+)"|([A-Za-z0-9_-]+))/g;
const WITH_ASPECTS_RE = /\bwith\s+den\.aspects\s*;\s*\[([^\]]*)\]/gs;
const IDENT_TOKEN_RE = /(?:"([^"]+)"|\b([A-Za-z0-9_-]+)\b)/g;
const REL_PATH_RE = /(?<![A-Za-z0-9_.\-/])(\.\.\/[A-Za-z0-9_./-]+)/g;
const HOME_PATH_RE = /(?<![A-Za-z0-9_.-])\/home\/[A-Za-z0-9_-]+/;
const BANNED_TOOLS_RE = /\b(home-manager|colmena)\b/;
const RAW_DISK_RE = /\/dev\/(?:nvme\d|sd[a-z])/;
const DEF_INPUT_RE = /^\s*flake-file\.inputs\.(?:"([^"]+)"|([A-Za-z0-9_-]+))\b/;
const REF_INPUT_RE = /\binputs\.(?:"([^"]+)"|([A-Za-z0-9_-]+))/g;
const SYSTEMD_SVC_RE = /\bsystemd\.(user\.)?services\.(?:"([^"]+)"|([A-Za-z0-9_@.-]+))\b/g;

export interface LayerConfig {
  readonly rank: number;
  readonly canDefineAspects: boolean;
  readonly canDefineHosts: boolean;
  readonly canEscapeDir: boolean;
  readonly aspectPrefix?: string;
}

export interface LayerSpec {
  readonly username: string;
  readonly layers: Record<string, LayerConfig>;
}

export interface ModuleFile {
  readonly layer: string;
  readonly rel: string;
  readonly path: string;
  readonly display: string;
  readonly cleaned: string;
  readonly lines: readonly string[];
}

export interface SymbolOwner {
  readonly layer: string;
  readonly file: string;
  readonly lineno: number;
  readonly loc: string;
}

export interface CheckContext {
  readonly modulesDir: string;
  readonly username: string;
  readonly usernameRe: RegExp;
  readonly layers: Record<string, LayerConfig>;
  readonly modules: readonly ModuleFile[];
  readonly aspects: ReadonlyMap<string, SymbolOwner>;
  readonly inputs: ReadonlyMap<string, SymbolOwner>;
  readonly systemdSvcs: ReadonlyMap<string, readonly { readonly layer: string; readonly loc: string }[]>;
}

type Rule = (ctx: CheckContext) => string[];

function escapeRegex(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function walkFiles(dir: string, predicate: (name: string) => boolean): string[] {
  const out: string[] = [];
  const entries = readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));
  for (const entry of entries) {
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push(...walkFiles(full, predicate));
    } else if (entry.isFile() && predicate(entry.name)) {
      out.push(full);
    }
  }
  return out;
}

function isRelativeTo(child: string, parent: string): boolean {
  const rel = relative(parent, child);
  return rel === "" || (!rel.startsWith("..") && !rel.startsWith(sep));
}

export function stripNixComments(text: string): string {
  const out: string[] = [];
  let i = 0;
  const n = text.length;
  let state: "code" | "block" | "str" | "indented" = "code";

  while (i < n) {
    const ch = text[i] ?? "";
    const nxt = i + 1 < n ? (text[i + 1] ?? "") : "";

    if (state === "block") {
      if (ch === "*" && nxt === "/") {
        out.push("  ");
        i += 2;
        state = "code";
      } else {
        out.push(ch === "\n" ? "\n" : " ");
        i += 1;
      }
    } else if (state === "str") {
      if (ch === "\\" && i + 1 < n) {
        out.push(ch + nxt);
        i += 2;
      } else {
        out.push(ch);
        i += 1;
        if (ch === '"') state = "code";
      }
    } else if (state === "indented") {
      if (ch === "'" && nxt === "'") {
        const third = i + 2 < n ? (text[i + 2] ?? "") : "";
        if (third === "'" || third === "$" || third === "\\") {
          out.push(text.slice(i, i + 3));
          i += 3;
        } else {
          out.push("''");
          i += 2;
          state = "code";
        }
      } else {
        out.push(ch);
        i += 1;
      }
    } else if (ch === "/" && nxt === "*") {
      out.push("  ");
      i += 2;
      state = "block";
    } else if (ch === "#") {
      const nl = text.indexOf("\n", i);
      const end = nl === -1 ? n : nl;
      out.push(" ".repeat(end - i));
      i = end;
    } else if (ch === '"') {
      out.push(ch);
      i += 1;
      state = "str";
    } else if (ch === "'" && nxt === "'") {
      out.push("''");
      i += 2;
      state = "indented";
    } else {
      out.push(ch);
      i += 1;
    }
  }

  return out.join("");
}

export function checkLayerEdge(
  layers: Record<string, LayerConfig>,
  srcLayer: string,
  dst: SymbolOwner,
  loc: string,
  kind: string,
  symbol: string,
  allowTooling = false,
): string | null {
  const srcRank = layers[srcLayer]!.rank;
  const dstRank = layers[dst.layer]!.rank;

  if (srcRank < 0) {
    if (allowTooling) return null;
    return `${loc}: tooling layer '${srcLayer}' cannot reference ${kind} '${symbol}' (${dst.loc})`;
  }
  if (dstRank > srcRank) {
    return `${loc}: upward ${kind} dependency '${srcLayer}' (ring ${srcRank}) -> '${dst.layer}' (ring ${dstRank}) via ${symbol} (${dst.loc})`;
  }
  if (srcRank === 1 && dstRank === 1 && srcLayer !== dst.layer) {
    return `${loc}: cross-domain ${kind} dependency '${srcLayer}' -> '${dst.layer}' via ${symbol} (${dst.loc})`;
  }
  return null;
}

export function buildContext(
  modulesDir: string,
  spec: LayerSpec,
): { readonly ctx: CheckContext; readonly errors: string[] } {
  const modules: ModuleFile[] = [];
  for (const filePath of walkFiles(modulesDir, (name) => name.endsWith(".nix"))) {
    const rel = relative(modulesDir, filePath);
    const parts = rel.split(sep);
    const top = parts[0] ?? "";
    if (top in spec.layers && !parts.some((p) => p.startsWith("_"))) {
      const cleaned = stripNixComments(readFileSync(filePath, "utf-8"));
      modules.push({
        layer: top,
        rel,
        path: filePath,
        display: `modules/${rel}`,
        cleaned,
        lines: cleaned.split("\n"),
      });
    }
  }

  const aspects = new Map<string, SymbolOwner>();
  const inputs = new Map<string, SymbolOwner>();
  const systemdSvcs = new Map<string, { readonly layer: string; readonly loc: string }[]>();
  const errors: string[] = [];

  for (const mod of modules) {
    const cfg = spec.layers[mod.layer]!;
    for (let idx = 0; idx < mod.lines.length; idx++) {
      const lineno = idx + 1;
      const line = mod.lines[idx]!;

      const defAspect = DEF_ASPECT_RE.exec(line);
      if (defAspect) {
        const name = defAspect[1] ?? defAspect[2]!;
        if (!cfg.canDefineAspects) {
          errors.push(`${mod.display}:${lineno}: layer '${mod.layer}' cannot define den.aspects.${name}`);
        }
        if (cfg.aspectPrefix && !name.startsWith(cfg.aspectPrefix)) {
          errors.push(
            `${mod.display}:${lineno}: aspect '${name}' in '${mod.layer}/' must start with '${cfg.aspectPrefix}'`,
          );
        }
        const prev = aspects.get(name);
        if (prev && prev.file !== mod.display) {
          errors.push(
            `${mod.display}:${lineno}: duplicate definition of den.aspects.${name} (already defined at ${prev.loc})`,
          );
        } else {
          aspects.set(name, {
            layer: mod.layer,
            file: mod.display,
            lineno,
            loc: `${mod.display}:${lineno}`,
          });
        }
      }

      if (DEF_HOST_RE.test(line) && !cfg.canDefineHosts) {
        errors.push(`${mod.display}:${lineno}: layer '${mod.layer}' cannot define den.hosts.* (only hosts/ may)`);
      }

      const defInput = DEF_INPUT_RE.exec(line);
      if (defInput) {
        const name = defInput[1] ?? defInput[2]!;
        inputs.set(name, {
          layer: mod.layer,
          file: mod.display,
          lineno,
          loc: `${mod.display}:${lineno}`,
        });
      }

      if (cfg.rank === 1) {
        for (const m of line.matchAll(SYSTEMD_SVC_RE)) {
          const key = `${m[1] ? "user." : ""}${m[2] ?? m[3]!}`;
          const list = systemdSvcs.get(key) ?? [];
          list.push({ layer: mod.layer, loc: `${mod.display}:${lineno}` });
          systemdSvcs.set(key, list);
        }
      }
    }
  }

  return {
    ctx: {
      modulesDir,
      username: spec.username,
      usernameRe: new RegExp(`(?<![A-Za-z0-9_-])${escapeRegex(spec.username)}(?![A-Za-z0-9_-])`),
      layers: spec.layers,
      modules,
      aspects,
      inputs,
      systemdSvcs,
    },
    errors,
  };
}

function ruleTopLevelDirs(ctx: CheckContext): string[] {
  const errs: string[] = [];
  const entries = readdirSync(ctx.modulesDir, { withFileTypes: true }).sort((a, b) =>
    a.name.localeCompare(b.name),
  );
  for (const entry of entries) {
    if (entry.name.startsWith("_")) continue;
    if (!entry.isDirectory()) {
      errs.push(
        `modules/${entry.name}: top-level files are not allowed under modules/; place in a layer directory (${Object.keys(ctx.layers).join(", ")})`,
      );
    } else if (!(entry.name in ctx.layers)) {
      errs.push(`modules/${entry.name}: unknown layer directory; register it in modules/flake/layers.nix`);
    }
  }
  return errs;
}

function ruleAspectRefs(ctx: CheckContext): string[] {
  const errs: string[] = [];
  for (const mod of ctx.modules) {
    const refs: { readonly lineno: number; readonly target: string }[] = [];
    for (let idx = 0; idx < mod.lines.length; idx++) {
      const lineno = idx + 1;
      const line = mod.lines[idx]!;
      const defM = DEF_ASPECT_RE.exec(line);
      const tail = defM ? line.slice(defM[0].length) : line;
      for (const m of tail.matchAll(REF_ASPECT_RE)) {
        refs.push({ lineno, target: m[1] ?? m[2]! });
      }
    }
    for (const withM of mod.cleaned.matchAll(WITH_ASPECTS_RE)) {
      const base = mod.cleaned.slice(0, withM.index ?? 0).split("\n").length;
      const body = withM[1] ?? "";
      for (const tok of body.matchAll(IDENT_TOKEN_RE)) {
        const lineOffset = body.slice(0, tok.index ?? 0).split("\n").length - 1;
        refs.push({ lineno: base + lineOffset, target: tok[1] ?? tok[2]! });
      }
    }

    for (const { lineno, target } of refs) {
      const owner = ctx.aspects.get(target);
      if (owner) {
        const err = checkLayerEdge(
          ctx.layers,
          mod.layer,
          owner,
          `${mod.display}:${lineno}`,
          "aspect",
          `den.aspects.${target}`,
        );
        if (err) errs.push(err);
      }
    }
  }
  return errs;
}

function ruleInputRefs(ctx: CheckContext): string[] {
  const errs: string[] = [];
  for (const mod of ctx.modules) {
    for (let idx = 0; idx < mod.lines.length; idx++) {
      const lineno = idx + 1;
      const line = mod.lines[idx]!;
      if (DEF_INPUT_RE.test(line)) continue;
      for (const m of line.matchAll(REF_INPUT_RE)) {
        const target = m[1] ?? m[2]!;
        const owner = ctx.inputs.get(target);
        if (owner) {
          const err = checkLayerEdge(
            ctx.layers,
            mod.layer,
            owner,
            `${mod.display}:${lineno}`,
            "input",
            `inputs.${target}`,
            true,
          );
          if (err) errs.push(err);
        }
      }
    }
  }
  return errs;
}

function rulePathEscapes(ctx: CheckContext): string[] {
  const errs: string[] = [];
  const generatedConfigDir = resolve(realpathSync(ctx.modulesDir), "..", "config", "generated");
  for (const mod of ctx.modules) {
    if (ctx.layers[mod.layer]!.canEscapeDir) continue;
    const layerRoot = realpathSync(join(ctx.modulesDir, mod.layer));
    const modDir = realpathSync(dirname(mod.path));
    for (let idx = 0; idx < mod.lines.length; idx++) {
      const lineno = idx + 1;
      const line = mod.lines[idx]!;
      for (const m of line.matchAll(REL_PATH_RE)) {
        const relTarget = m[1]!;
        const resolved = resolve(modDir, relTarget);
        if (isRelativeTo(resolved, layerRoot)) continue;
        if (isRelativeTo(resolved, generatedConfigDir)) {
          const genRel = relative(generatedConfigDir, resolved);
          if ((genRel === "identity.json" || genRel === "identity.nix") && mod.rel !== "core/identity.nix") {
            errs.push(
              `${mod.display}:${lineno}: personal-state '${relTarget}' may only be read from core/identity.nix`,
            );
          } else if (
            (genRel === "hosts.json" ||
              genRel === "hosts.nix" ||
              genRel === "host-extras.json" ||
              genRel === "host-extras.nix") &&
            mod.layer !== "hosts"
          ) {
            errs.push(
              `${mod.display}:${lineno}: host data '${relTarget}' may only be read from hosts/`,
            );
          }
          continue;
        }
        errs.push(`${mod.display}:${lineno}: relative path '${relTarget}' escapes layer '${mod.layer}/'`);
      }
    }
  }
  return errs;
}

function ruleIdentityLeaks(ctx: CheckContext): string[] {
  const errs: string[] = [];
  for (const mod of ctx.modules) {
    if (mod.layer === "hosts" || mod.rel === "core/identity.nix") continue;
    for (let idx = 0; idx < mod.lines.length; idx++) {
      const lineno = idx + 1;
      const line = mod.lines[idx]!;
      if (ctx.usernameRe.test(line)) {
        errs.push(
          `${mod.display}:${lineno}: hardcoded identity username '${ctx.username}' outside core/identity.nix or hosts/`,
        );
      }
      if (HOME_PATH_RE.test(line)) {
        errs.push(
          `${mod.display}:${lineno}: hardcoded '/home/<user>' path outside hosts/ (use config.directory or $HOME)`,
        );
      }
    }
  }
  return errs;
}

function ruleBannedTools(ctx: CheckContext): string[] {
  const errs: string[] = [];
  for (const mod of ctx.modules) {
    if (mod.layer === "flake") continue;
    for (let idx = 0; idx < mod.lines.length; idx++) {
      const lineno = idx + 1;
      const line = mod.lines[idx]!;
      const m = BANNED_TOOLS_RE.exec(line);
      if (m) {
        errs.push(`${mod.display}:${lineno}: banned tool '${m[1]}' is not allowed in this repo`);
      }
    }
  }
  return errs;
}

function ruleSystemdDomains(ctx: CheckContext): string[] {
  const errs: string[] = [];
  for (const key of [...ctx.systemdSvcs.keys()].sort()) {
    const entries = ctx.systemdSvcs.get(key)!;
    const domains = [...new Set(entries.map((e) => e.layer))].sort();
    if (domains.length > 1) {
      const locs = entries.map((e) => e.loc).join(", ");
      errs.push(`systemd.${key}: cross-domain Ring 1 mutation across ${domains.join(", ")} (${locs})`);
    }
  }
  return errs;
}

function ruleDiskoDevices(ctx: CheckContext): string[] {
  const errs: string[] = [];
  const hostsDir = join(ctx.modulesDir, "hosts");
  try {
    if (!statSync(hostsDir).isDirectory()) return errs;
  } catch {
    return errs;
  }
  for (const diskPath of walkFiles(hostsDir, (name) => name === "_disk.nix")) {
    const rel = relative(ctx.modulesDir, diskPath);
    const cleaned = stripNixComments(readFileSync(diskPath, "utf-8"));
    const lines = cleaned.split("\n");
    for (let idx = 0; idx < lines.length; idx++) {
      const m = RAW_DISK_RE.exec(lines[idx]!);
      if (m) {
        errs.push(
          `modules/${rel}:${idx + 1}: raw disk device '${m[0]}' is not allowed in disko; use /dev/disk/by-id/...`,
        );
      }
    }
  }
  return errs;
}

const RULES: readonly Rule[] = [
  ruleTopLevelDirs,
  ruleAspectRefs,
  ruleInputRefs,
  rulePathEscapes,
  ruleIdentityLeaks,
  ruleBannedTools,
  ruleSystemdDomains,
  ruleDiskoDevices,
];

export function runLayerChecks(
  modulesDir: string,
  spec: LayerSpec,
): { readonly ok: boolean; readonly errors: readonly string[]; readonly moduleCount: number; readonly aspectCount: number } {
  const { ctx, errors } = buildContext(modulesDir, spec);
  for (const rule of RULES) {
    errors.push(...rule(ctx));
  }
  return {
    ok: errors.length === 0,
    errors,
    moduleCount: ctx.modules.length,
    aspectCount: ctx.aspects.size,
  };
}

function main(): void {
  const rawSpec = env["LAYER_SPEC"];
  const modulesDir = env["MODULES_DIR"];
  if (!rawSpec || !modulesDir) {
    console.error("LAYER_SPEC and MODULES_DIR environment variables are required");
    exit(2);
  }

  const spec = JSON.parse(rawSpec) as LayerSpec;
  const res = runLayerChecks(modulesDir, spec);
  if (!res.ok) {
    console.error("Layer boundary violations found:");
    for (const err of res.errors) {
      console.error(`  - ${err}`);
    }
    exit(1);
  }

  console.log(
    `Layer boundaries OK: checked ${res.moduleCount} Nix modules across ${Object.keys(spec.layers).length} layers (${res.aspectCount} aspects).`,
  );
}

if (import.meta.main) {
  main();
}
