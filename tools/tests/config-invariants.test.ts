import { describe, expect, test } from "bun:test";
import keymaps from "../../config/core/keymaps.ts";
import type { KeyCombo } from "../../config/types/core.ts";
import { renderArtifacts } from "../src/build-config.ts";

function asList(combo: KeyCombo): readonly string[] {
  return typeof combo === "string" ? [combo] : combo;
}

function collectWmBinds(modKey: "super" | "alt"): string[] {
  const binds: string[] = [];
  const wm = keymaps.wm;
  const staticFields: readonly KeyCombo[] = [
    wm.overview,
    wm.closeWindow,
    wm.maximize,
    wm.fullscreen,
    wm.toggleFloat,
    wm.quit,
    wm.focusLeft,
    wm.focusDown,
    wm.focusUp,
    wm.focusRight,
    wm.moveLeft,
    wm.moveDown,
    wm.moveUp,
    wm.moveRight,
  ];

  for (const combo of staticFields) {
    binds.push(...asList(combo));
  }
  for (const entry of wm.exec) {
    binds.push(...asList(entry.key));
  }
  binds.push(modKey === "alt" ? wm.lockBind.altModKey : wm.lockBind.defaultKey);
  return binds;
}

describe("config invariants", () => {
  test("keymaps have no duplicate WM binds for super or alt modKey", () => {
    for (const modKey of ["super", "alt"] as const) {
      const binds = collectWmBinds(modKey);
      const seen = new Set<string>();
      const duplicates: string[] = [];
      for (const b of binds) {
        if (seen.has(b)) duplicates.push(b);
        seen.add(b);
      }
      expect(duplicates).toEqual([]);
    }
  });

  test("renderArtifacts produces valid JSON for all 5 config artifacts", async () => {
    const artifacts = await renderArtifacts();
    expect(Object.keys(artifacts).sort()).toEqual([
      "apps.json",
      "core.json",
      "host-extras.json",
      "hosts.json",
      "identity.json",
    ]);
    for (const content of Object.values(artifacts)) {
      expect(typeof JSON.parse(content)).toBe("object");
    }
  });
});
