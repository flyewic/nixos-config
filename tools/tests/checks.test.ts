import { describe, expect, test } from "bun:test";
import { diffManifests, extractManifestPath } from "../src/check-hjem-parity.ts";
import { validateTextConfig } from "../src/check-rendered-configs.ts";
import type { HjemManifest } from "../src/types.ts";

describe("check-hjem-parity", () => {
  test("extracts embedded store manifest path", () => {
    const script = `exec hjem --manifest '/nix/store/abc123def456-manifest-flye.json'`;
    expect(extractManifestPath(script)).toBe("/nix/store/abc123def456-manifest-flye.json");
  });

  test("passes on identical manifests regardless of order", () => {
    const a: HjemManifest = {
      version: 3,
      files: [
        { target: "/home/u/.config/b.toml", source: "/nix/store/bbb", type: "symlink", clobber: true },
        { target: "/home/u/.config/a.json", source: "/nix/store/aaa", type: "copy", clobber: true },
      ],
    };
    const b: HjemManifest = {
      version: 3,
      files: [
        { clobber: true, source: "/nix/store/aaa", target: "/home/u/.config/a.json", type: "copy" },
        { target: "/home/u/.config/b.toml", source: "/nix/store/bbb", type: "symlink", clobber: true },
      ],
    };
    const res = diffManifests(a, b);
    expect(res.ok).toBe(true);
    expect(res.count).toBe(2);
  });

  test("detects missing and mismatched targets", () => {
    const a: HjemManifest = {
      version: 3,
      files: [
        { target: "/home/u/.config/a.json", source: "/nix/store/aaa", type: "symlink" },
        { target: "/home/u/.config/only-os", source: "/nix/store/os", type: "symlink" },
      ],
    };
    const b: HjemManifest = {
      version: 3,
      files: [
        { target: "/home/u/.config/a.json", source: "/nix/store/different", type: "symlink" },
        { target: "/home/u/.config/only-st", source: "/nix/store/st", type: "symlink" },
      ],
    };
    const res = diffManifests(a, b);
    expect(res.ok).toBe(false);
    expect(res.onlyInNixos).toEqual(["/home/u/.config/only-os"]);
    expect(res.onlyInStandalone).toEqual(["/home/u/.config/only-st"]);
    expect(res.mismatches).toHaveLength(1);
  });
});

describe("check-rendered-configs", () => {
  test("accepts valid JSON and TOML", () => {
    expect(validateTextConfig("vm", "zed/settings.json", "/s", '{"a": 1}').errors).toEqual([]);
    expect(validateTextConfig("vm", "umbriel/config.toml", "/s", 'mod = "Alt"\n').errors).toEqual([]);
  });

  test("rejects broken JSON and TOML", () => {
    expect(validateTextConfig("vm", "zed/settings.json", "/s", "{bad").errors).toHaveLength(1);
    expect(validateTextConfig("vm", "umbriel/config.toml", "/s", "key = [unclosed").errors).toHaveLength(1);
  });

  test("rejects unrendered @nixos: placeholders and directives, allows prose comment", () => {
    expect(
      validateTextConfig("vm", "umbriel/config.toml", "/s", 'theme = "@nixos:kroma.cursor.name@"').errors,
    ).toHaveLength(1);
    expect(
      validateTextConfig("vm", "niri/config.kdl", "/s", "// @nixos:if kroma.cursor.name\n").errors,
    ).toHaveLength(1);
    expect(
      validateTextConfig("vm", "umbriel/config.toml", "/s", "# `@nixos:*` markers are rendered per host\n").errors,
    ).toEqual([]);
  });
});
