import { describe, expect, test } from "bun:test";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { checkLayerEdge, runLayerChecks, stripNixComments, type LayerSpec } from "../src/check-layers.ts";

const TEST_SPEC: LayerSpec = {
  username: "alice",
  layers: {
    flake: { rank: -1, canDefineAspects: false, canDefineHosts: false, canEscapeDir: true },
    core: { rank: 0, canDefineAspects: true, canDefineHosts: false, canEscapeDir: false },
    desktop: { rank: 1, canDefineAspects: true, canDefineHosts: false, canEscapeDir: false },
    audio: { rank: 1, canDefineAspects: true, canDefineHosts: false, canEscapeDir: false },
    presets: { rank: 2, canDefineAspects: true, canDefineHosts: false, canEscapeDir: false, aspectPrefix: "preset-" },
    hosts: { rank: 3, canDefineAspects: true, canDefineHosts: true, canEscapeDir: false },
  },
};

describe("stripNixComments", () => {
  test("strips line and block comments while preserving strings and line counts", () => {
    const src = `# top comment\nlet\n  s = "keep # inside string";\n  /* multi\n     line */\n  x = 1;\nin x`;
    const cleaned = stripNixComments(src);
    expect(cleaned.split("\n")).toHaveLength(src.split("\n").length);
    expect(cleaned).toContain('"keep # inside string"');
    expect(cleaned.includes("top comment")).toBe(false);
    expect(cleaned.includes("multi")).toBe(false);
  });
});

describe("checkLayerEdge", () => {
  test("rejects upward and cross-domain Ring 1 edges", () => {
    const desktopOwner = { layer: "desktop", file: "modules/desktop/a.nix", lineno: 1, loc: "modules/desktop/a.nix:1" };
    const coreOwner = { layer: "core", file: "modules/core/a.nix", lineno: 1, loc: "modules/core/a.nix:1" };

    expect(checkLayerEdge(TEST_SPEC.layers, "core", desktopOwner, "loc", "aspect", "den.aspects.a")).toContain(
      "upward aspect dependency",
    );
    expect(checkLayerEdge(TEST_SPEC.layers, "audio", desktopOwner, "loc", "aspect", "den.aspects.a")).toContain(
      "cross-domain aspect dependency",
    );
    expect(checkLayerEdge(TEST_SPEC.layers, "desktop", coreOwner, "loc", "aspect", "den.aspects.c")).toBe(null);
  });
});

describe("runLayerChecks", () => {
  test("catches identity leaks, banned tools, raw disko devices, and bad preset prefixes", () => {
    const root = mkdtempSync(join(tmpdir(), "layers-test-"));
    try {
      mkdirSync(join(root, "core"), { recursive: true });
      mkdirSync(join(root, "presets"), { recursive: true });
      mkdirSync(join(root, "hosts/box"), { recursive: true });

      writeFileSync(join(root, "core/bad.nix"), `{ ... }: { users.users.alice = {}; foo = "home-manager"; }\n`);
      writeFileSync(join(root, "presets/wrong.nix"), `{ ... }:\n{\n  den.aspects.no-prefix = {};\n}\n`);
      writeFileSync(join(root, "hosts/box/_disk.nix"), `{ ... }: { device = "/dev/nvme0n1"; }\n`);

      const res = runLayerChecks(root, TEST_SPEC);
      expect(res.ok).toBe(false);
      expect(res.errors.some((e) => e.includes("hardcoded identity username 'alice'"))).toBe(true);
      expect(res.errors.some((e) => e.includes("banned tool 'home-manager'"))).toBe(true);
      expect(res.errors.some((e) => e.includes("must start with 'preset-'"))).toBe(true);
      expect(res.errors.some((e) => e.includes("raw disk device '/dev/nvme0'"))).toBe(true);
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  });

  test("enforces personal-state boundaries on config/generated imports", () => {
    const repo = mkdtempSync(join(tmpdir(), "layers-gen-test-"));
    try {
      const mods = join(repo, "modules");
      mkdirSync(join(mods, "core"), { recursive: true });
      mkdirSync(join(mods, "desktop"), { recursive: true });
      mkdirSync(join(mods, "hosts/box"), { recursive: true });
      mkdirSync(join(repo, "config/generated"), { recursive: true });

      writeFileSync(join(mods, "core/identity.nix"), `{ ... }: { x = import ../../config/generated/identity.nix; }\n`);
      writeFileSync(join(mods, "hosts/box/default.nix"), `{ ... }: { x = import ../../../config/generated/hosts.nix; y = import ../../../config/generated/host-extras.nix; }\n`);
      writeFileSync(join(mods, "desktop/good.nix"), `{ ... }: { x = import ../../config/generated/apps.nix; y = import ../../config/generated/core.nix; }\n`);
      writeFileSync(
        join(mods, "desktop/bad.nix"),
        `{ ... }: { a = import ../../config/generated/identity.nix; b = import ../../config/generated/hosts.nix; c = import ../../config/generated/host-extras.json; }\n`,
      );

      const res = runLayerChecks(mods, TEST_SPEC);
      expect(res.ok).toBe(false);
      expect(res.errors.some((e) => e.includes("desktop/bad.nix") && e.includes("identity.nix"))).toBe(true);
      expect(res.errors.some((e) => e.includes("desktop/bad.nix") && e.includes("hosts.nix"))).toBe(true);
      expect(res.errors.some((e) => e.includes("desktop/bad.nix") && e.includes("host-extras.json"))).toBe(true);
      expect(res.errors.some((e) => e.startsWith("modules/core/identity.nix:"))).toBe(false);
      expect(res.errors.some((e) => e.startsWith("modules/hosts/box/default.nix:"))).toBe(false);
      expect(res.errors.some((e) => e.startsWith("modules/desktop/good.nix:"))).toBe(false);
    } finally {
      rmSync(repo, { recursive: true, force: true });
    }
  });
});
