import { describe, expect, test } from "bun:test";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import keymaps from "../../config/core/keymaps.ts";
import type { KeyCombo } from "../../config/types/core.ts";
import { loadTree, renderArtifacts } from "../src/build-config.ts";

function asList(combo: KeyCombo): readonly string[] {
  return typeof combo === "string" ? [combo] : combo;
}

function normalizeCombo(combo: string, modKey: "super" | "alt"): string {
  const parts = combo
    .toLowerCase()
    .split("+")
    .map((p) => (p === "mod" ? modKey : p));
  const key = parts.pop()!;
  return [...parts.sort(), key].join("+");
}

function findDuplicates(binds: readonly string[]): string[] {
  const seen = new Set<string>();
  const duplicates: string[] = [];
  for (const b of binds) {
    if (seen.has(b)) duplicates.push(b);
    seen.add(b);
  }
  return duplicates;
}

function collectWmBinds(modKey: "super" | "alt"): string[] {
  const binds: string[] = [];
  for (const [field, value] of Object.entries(keymaps.wm)) {
    if (field === "exec" || field === "lockBind") continue;
    for (const combo of asList(value as KeyCombo)) {
      binds.push(normalizeCombo(combo, modKey));
    }
  }
  for (const entry of keymaps.wm.exec) {
    for (const combo of asList(entry.key)) {
      binds.push(normalizeCombo(combo, modKey));
    }
  }
  const lockKey = modKey === "alt" ? keymaps.wm.lockBind.altModKey : keymaps.wm.lockBind.defaultKey;
  binds.push(normalizeCombo(lockKey, modKey));
  return binds;
}

describe("config invariants", () => {
  test("keymaps have no duplicate WM binds after resolving modKey", () => {
    for (const modKey of ["super", "alt"] as const) {
      expect(findDuplicates(collectWmBinds(modKey))).toEqual([]);
    }
  });

  test("editor and terminal keymaps have no duplicate binds", () => {
    const editorBinds = Object.values(keymaps.editor).flatMap((v) =>
      asList(v).map((c) => normalizeCombo(c, "super")),
    );
    const terminalBinds = Object.values(keymaps.terminal).flatMap((v) =>
      asList(v).map((c) => normalizeCombo(c, "super")),
    );
    expect(findDuplicates(editorBinds)).toEqual([]);
    expect(findDuplicates(terminalBinds)).toEqual([]);
  });

  test("renderArtifacts produces valid JSON objects for all 5 config artifacts", async () => {
    const artifacts = await renderArtifacts();
    expect(Object.keys(artifacts).sort()).toEqual([
      "apps.json",
      "core.json",
      "host-extras.json",
      "hosts.json",
      "identity.json",
    ]);
    for (const content of Object.values(artifacts)) {
      const parsed: unknown = JSON.parse(content);
      expect(parsed !== null && typeof parsed === "object" && !Array.isArray(parsed)).toBe(true);
    }
  });

  test("loadTree skips _-prefixed and .d.ts files, resolves default.ts, and collects extras", async () => {
    const root = mkdtempSync(join(tmpdir(), "build-config-test-"));
    try {
      mkdirSync(join(root, "sub"), { recursive: true });
      mkdirSync(join(root, "_ignored"), { recursive: true });
      writeFileSync(join(root, "alpha.ts"), "export default { ok: true };\nexport const extras = { mem: 1 };\n");
      writeFileSync(join(root, "sub", "default.ts"), "export default { nested: 1 };\n");
      writeFileSync(join(root, "_private.ts"), "export default { skip: true };\n");
      writeFileSync(join(root, "_ignored", "x.ts"), "export default { skip: true };\n");
      writeFileSync(join(root, "types.d.ts"), "export type Foo = string;\n");

      const tree = await loadTree(root);
      expect(Object.keys(tree.entries)).toEqual(["alpha", "sub"]);
      expect(tree.extras).toEqual({ alpha: { mem: 1 } });
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  });

  test("loadTree rejects duplicate keys and missing default exports", async () => {
    const dupRoot = mkdtempSync(join(tmpdir(), "build-config-dup-"));
    const noDefaultRoot = mkdtempSync(join(tmpdir(), "build-config-nodef-"));
    try {
      mkdirSync(join(dupRoot, "foo"), { recursive: true });
      writeFileSync(join(dupRoot, "foo.ts"), "export default 1;\n");
      writeFileSync(join(dupRoot, "foo", "default.ts"), "export default 2;\n");

      let dupErr = "";
      try {
        await loadTree(dupRoot);
      } catch (e) {
        dupErr = String(e);
      }
      expect(dupErr).toContain('Duplicate config key "foo"');

      writeFileSync(join(noDefaultRoot, "bad.ts"), "export const x = 1;\n");
      let noDefErr = "";
      try {
        await loadTree(noDefaultRoot);
      } catch (e) {
        noDefErr = String(e);
      }
      expect(noDefErr).toContain("must have a default export");
    } finally {
      rmSync(dupRoot, { recursive: true, force: true });
      rmSync(noDefaultRoot, { recursive: true, force: true });
    }
  });
});
