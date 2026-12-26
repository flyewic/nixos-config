import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { basename, dirname, join, resolve } from "node:path";
import { argv, exit } from "node:process";
import identity from "../../config/identity.ts";

const CONFIG_ROOT = resolve(import.meta.dir, "../../config");

interface DiscoveredModule {
  readonly default?: unknown;
  readonly extras?: unknown;
}

function cmpCodeUnits(a: string, b: string): number {
  return a < b ? -1 : a > b ? 1 : 0;
}

function walkTsFiles(dir: string): string[] {
  const files: string[] = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    if (entry.name.startsWith("_")) continue;
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      files.push(...walkTsFiles(full));
    } else if (entry.isFile() && entry.name.endsWith(".ts") && !entry.name.endsWith(".d.ts")) {
      files.push(full);
    }
  }
  return files.sort(cmpCodeUnits);
}

function keyForFile(filePath: string): string {
  const base = basename(filePath);
  if (base === "default.ts") {
    return basename(dirname(filePath));
  }
  return basename(filePath, ".ts");
}

export async function loadTree(dir: string): Promise<{
  readonly entries: Record<string, unknown>;
  readonly extras: Record<string, unknown>;
}> {
  const files = walkTsFiles(dir);
  const rawEntries: Array<[string, unknown]> = [];
  const rawExtras: Array<[string, unknown]> = [];
  const seen = new Map<string, string>();

  for (const file of files) {
    const key = keyForFile(file);
    const prev = seen.get(key);
    if (prev !== undefined) {
      throw new Error(`Duplicate config key "${key}" from ${prev} and ${file}`);
    }
    seen.set(key, file);

    const mod = (await import(file)) as DiscoveredModule;
    if (mod.default === undefined) {
      throw new Error(`Config module ${file} must have a default export`);
    }
    rawEntries.push([key, mod.default]);
    if (mod.extras !== undefined) {
      rawExtras.push([key, mod.extras]);
    }
  }

  rawEntries.sort(([a], [b]) => cmpCodeUnits(a, b));
  rawExtras.sort(([a], [b]) => cmpCodeUnits(a, b));

  return {
    entries: Object.fromEntries(rawEntries),
    extras: Object.fromEntries(rawExtras),
  };
}

export async function renderArtifacts(
  configRoot: string = CONFIG_ROOT,
): Promise<Readonly<Record<string, string>>> {
  const [hostsTree, coreTree, appsTree] = await Promise.all([
    loadTree(join(configRoot, "hosts")),
    loadTree(join(configRoot, "core")),
    loadTree(join(configRoot, "apps")),
  ]);

  return {
    "identity.json": `${JSON.stringify(identity, null, 2)}\n`,
    "hosts.json": `${JSON.stringify(hostsTree.entries, null, 2)}\n`,
    "host-extras.json": `${JSON.stringify(hostsTree.extras, null, 2)}\n`,
    "core.json": `${JSON.stringify(coreTree.entries, null, 2)}\n`,
    "apps.json": `${JSON.stringify(appsTree.entries, null, 2)}\n`,
  };
}

async function main(): Promise<void> {
  const args = argv.slice(2);
  let checkOnly = false;
  let outDir = join(CONFIG_ROOT, "generated");

  for (let i = 0; i < args.length; i++) {
    const arg = args[i]!;
    if (arg === "--check") {
      checkOnly = true;
    } else if (!arg.startsWith("-")) {
      outDir = arg;
    } else {
      console.error(`build-config: unknown argument: ${arg}`);
      exit(2);
    }
  }

  const artifacts = await renderArtifacts();

  if (checkOnly) {
    const stale: string[] = [];
    for (const [name, expected] of Object.entries(artifacts)) {
      const dest = join(outDir, name);
      const actual = existsSync(dest) ? readFileSync(dest, "utf-8") : null;
      if (actual !== expected) {
        stale.push(dest);
      }
    }
    if (stale.length > 0) {
      console.error("Generated config JSON is out of sync with config/*.ts:");
      for (const p of stale) {
        console.error(`  - ${p}`);
      }
      console.error("Run `malm run gen-config` to regenerate.");
      exit(1);
    }
    console.log(`Config JSON OK (${Object.keys(artifacts).length} files in sync)`);
    return;
  }

  mkdirSync(outDir, { recursive: true });
  for (const [name, content] of Object.entries(artifacts)) {
    const dest = join(outDir, name);
    writeFileSync(dest, content);
    console.log(`Wrote ${dest}`);
  }
}

if (import.meta.main) {
  await main();
}
