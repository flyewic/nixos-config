import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { argv, exit } from "node:process";
import { apps } from "../../config/apps/index.ts";
import { core } from "../../config/core/index.ts";
import { hostExtras } from "../../config/hosts/extras.ts";
import { hosts } from "../../config/hosts/index.ts";
import { identity } from "../../config/identity.ts";

export function renderArtifacts(): Readonly<Record<string, string>> {
  return {
    "identity.json": `${JSON.stringify(identity, null, 2)}\n`,
    "hosts.json": `${JSON.stringify(hosts, null, 2)}\n`,
    "host-extras.json": `${JSON.stringify(hostExtras, null, 2)}\n`,
    "core.json": `${JSON.stringify(core, null, 2)}\n`,
    "apps.json": `${JSON.stringify(apps, null, 2)}\n`,
  };
}

function main(): void {
  const args = argv.slice(2);
  let checkOnly = false;
  let outDir = "config/generated";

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

  const artifacts = renderArtifacts();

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
  main();
}
