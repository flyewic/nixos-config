import { readFileSync } from "node:fs";
import { argv, exit } from "node:process";
import type { HjemFileEntry, HjemManifest, ParityMismatch, ParityResult } from "./types.ts";

const EMBEDDED_MANIFEST_RE = /\/nix\/store\/[a-z0-9]+-manifest-[^'"\s]+\.json/;

function canonicalizeEntry(entry: HjemFileEntry): string {
  const keys = Object.keys(entry).sort();
  const ordered: Record<string, unknown> = {};
  for (const k of keys) {
    ordered[k] = (entry as unknown as Record<string, unknown>)[k];
  }
  return JSON.stringify(ordered);
}

export function extractManifestPath(relinkScript: string): string | null {
  const match = EMBEDDED_MANIFEST_RE.exec(relinkScript);
  return match ? match[0] : null;
}

export function diffManifests(osManifest: HjemManifest, standaloneManifest: HjemManifest): ParityResult {
  const osByTarget = new Map<string, HjemFileEntry>();
  for (const file of osManifest.files) {
    osByTarget.set(file.target, file);
  }

  const stByTarget = new Map<string, HjemFileEntry>();
  for (const file of standaloneManifest.files) {
    stByTarget.set(file.target, file);
  }

  const onlyInNixos: string[] = [];
  const onlyInStandalone: string[] = [];
  const mismatches: ParityMismatch[] = [];

  for (const [target, osEntry] of osByTarget) {
    const stEntry = stByTarget.get(target);
    if (!stEntry) {
      onlyInNixos.push(target);
    } else if (canonicalizeEntry(osEntry) !== canonicalizeEntry(stEntry)) {
      mismatches.push({ target, nixos: osEntry, standalone: stEntry });
    }
  }

  for (const target of stByTarget.keys()) {
    if (!osByTarget.has(target)) {
      onlyInStandalone.push(target);
    }
  }

  onlyInNixos.sort();
  onlyInStandalone.sort();
  mismatches.sort((a, b) => a.target.localeCompare(b.target));

  return {
    ok: onlyInNixos.length === 0 && onlyInStandalone.length === 0 && mismatches.length === 0,
    count: osByTarget.size,
    onlyInNixos,
    onlyInStandalone,
    mismatches,
  };
}

function main(): void {
  const [, , host, osManifestPath, relinkScriptPath] = argv;
  if (!host || !osManifestPath || !relinkScriptPath) {
    console.error("usage: check-hjem-parity.ts <host> <os-manifest.json> <hjem-relink-script>");
    exit(2);
  }

  const script = readFileSync(relinkScriptPath, "utf-8");
  const embeddedPath = extractManifestPath(script);
  if (!embeddedPath) {
    console.error(`${host}: could not locate embedded manifest path in ${relinkScriptPath}`);
    exit(1);
  }

  const osManifest = JSON.parse(readFileSync(osManifestPath, "utf-8")) as HjemManifest;
  const stManifest = JSON.parse(readFileSync(embeddedPath, "utf-8")) as HjemManifest;
  const result = diffManifests(osManifest, stManifest);

  if (!result.ok) {
    if (result.onlyInNixos.length > 0) {
      console.error(`${host}: only in NixOS hjem: ${JSON.stringify(result.onlyInNixos)}`);
    }
    if (result.onlyInStandalone.length > 0) {
      console.error(`${host}: only in standalone hjem-relink: ${JSON.stringify(result.onlyInStandalone)}`);
    }
    for (const m of result.mismatches) {
      console.error(
        `${host}: mismatch for ${m.target}:\n  nixos:      ${JSON.stringify(m.nixos)}\n  standalone: ${JSON.stringify(m.standalone)}`,
      );
    }
    exit(1);
  }

  console.log(`${host}: OK (${result.count} files match)`);
}

if (import.meta.main) {
  main();
}
