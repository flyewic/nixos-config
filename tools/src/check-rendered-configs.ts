import { readFileSync, statSync } from "node:fs";
import { argv, exit } from "node:process";
import type { HjemManifest, RenderedCheckResult } from "./types.ts";

export const UNRENDERED_MARKER_RE =
  /@(?:nixos|kroma):[A-Za-z0-9_.\-|]+@|^\s*(?:#|\/\/|--)\s*@(?:nixos|kroma):(?:if|endif|next|[A-Za-z0-9_.]+)\b/m;

export function validateTextConfig(
  host: string,
  target: string,
  source: string,
  text: string,
): { readonly kind: "json" | "toml" | "text"; readonly errors: readonly string[] } {
  const errors: string[] = [];

  if (!target.endsWith(".md") && UNRENDERED_MARKER_RE.test(text)) {
    errors.push(`${host}: unrendered template marker in ${target} (${source})`);
  }

  if (target.endsWith(".json")) {
    try {
      JSON.parse(text);
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      errors.push(`${host}: invalid JSON in ${target} (${source}): ${msg}`);
    }
    return { kind: "json", errors };
  }

  if (target.endsWith(".toml")) {
    try {
      Bun.TOML.parse(text);
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      errors.push(`${host}: invalid TOML in ${target} (${source}): ${msg}`);
    }
    return { kind: "toml", errors };
  }

  return { kind: "text", errors };
}

export function checkRenderedManifest(host: string, manifest: HjemManifest): RenderedCheckResult {
  let checkedJson = 0;
  let checkedToml = 0;
  let checkedText = 0;
  const errors: string[] = [];
  const decoder = new TextDecoder("utf-8", { fatal: true });

  for (const entry of manifest.files) {
    let isFile = false;
    try {
      isFile = statSync(entry.source).isFile();
    } catch {
      continue;
    }
    if (!isFile) {
      continue;
    }

    let raw: Uint8Array;
    try {
      raw = readFileSync(entry.source);
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      errors.push(`${host}: cannot read ${entry.target} (${entry.source}): ${msg}`);
      continue;
    }

    // Skip binary files (NUL byte heuristic).
    if (raw.includes(0)) {
      continue;
    }

    let text: string;
    try {
      text = decoder.decode(raw);
    } catch {
      continue;
    }

    checkedText += 1;
    const res = validateTextConfig(host, entry.target, entry.source, text);
    if (res.kind === "json") checkedJson += 1;
    if (res.kind === "toml") checkedToml += 1;
    errors.push(...res.errors);
  }

  return {
    ok: errors.length === 0,
    checkedJson,
    checkedToml,
    checkedText,
    errors,
  };
}

function main(): void {
  const [, , host, manifestPath] = argv;
  if (!host || !manifestPath) {
    console.error("usage: check-rendered-configs.ts <host> <manifest.json>");
    exit(2);
  }

  const manifest = JSON.parse(readFileSync(manifestPath, "utf-8")) as HjemManifest;
  const result = checkRenderedManifest(host, manifest);

  if (!result.ok) {
    for (const err of result.errors) {
      console.error(err);
    }
    exit(1);
  }

  console.log(
    `${host}: OK (${result.checkedJson} JSON, ${result.checkedToml} TOML, ${result.checkedText} text files validated)`,
  );
}

if (import.meta.main) {
  main();
}
