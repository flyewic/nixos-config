import { describe, expect, test } from "bun:test";
import {
  diffChangedTargets,
  isValidManifest,
  matchShellGlob,
  mergeManifests,
  selectHooksToRun,
  type RelinkHook,
} from "../src/hjem-relink.ts";
import type { HjemManifest } from "../src/types.ts";

describe("hjem-relink helpers", () => {
  test("validates manifest shapes", () => {
    expect(isValidManifest({ version: 3, files: [] })).toBe(true);
    expect(isValidManifest({ version: 3 })).toBe(true);
    expect(isValidManifest(null)).toBe(false);
    expect(isValidManifest([])).toBe(false);
    expect(isValidManifest({ files: "not-array" })).toBe(false);
  });

  test("merges system manifest over relink manifest by target", () => {
    const relink: HjemManifest = {
      version: 3,
      files: [
        { target: "/home/u/.config/a", source: "/nix/store/old-a", type: "symlink" },
        { target: "/home/u/.config/only-relink", source: "/nix/store/r", type: "symlink" },
      ],
    };
    const sys: HjemManifest = {
      version: 3,
      files: [{ target: "/home/u/.config/a", source: "/nix/store/new-a", type: "symlink" }],
    };
    const merged = mergeManifests(relink, sys);
    expect(merged.files).toHaveLength(2);
    const a = merged.files.find((f) => f.target === "/home/u/.config/a");
    expect(a?.source).toBe("/nix/store/new-a");
  });

  test("diffs changed, added, and removed targets", () => {
    const oldM: HjemManifest = {
      version: 3,
      files: [
        { target: "/home/u/.config/same", source: "/nix/store/1", type: "symlink" },
        { target: "/home/u/.config/changed", source: "/nix/store/2", type: "symlink" },
        { target: "/home/u/.config/removed", source: "/nix/store/3", type: "symlink" },
      ],
    };
    const newM: HjemManifest = {
      version: 3,
      files: [
        { target: "/home/u/.config/same", source: "/nix/store/1", type: "symlink" },
        { target: "/home/u/.config/changed", source: "/nix/store/2-new", type: "symlink" },
        { target: "/home/u/.config/added", source: "/nix/store/4", type: "copy" },
      ],
    };
    expect(diffChangedTargets(oldM, newM)).toEqual([
      "/home/u/.config/added",
      "/home/u/.config/changed",
      "/home/u/.config/removed",
    ]);
  });

  test("matches shell globs and selects hooks", () => {
    expect(matchShellGlob("*/.config/umbriel/*", "/home/flye/.config/umbriel/config.toml")).toBe(true);
    expect(matchShellGlob("*/.config/umbriel/*", "/home/flye/.config/niri/config.kdl")).toBe(false);

    const hooks: RelinkHook[] = [
      { name: "umbriel", patterns: ["*/.config/umbriel/*"], command: "true" },
      { name: "noctalia", patterns: ["*/.config/noctalia/*", "*/.local/share/noctalia/*"], command: "true" },
    ];
    expect(selectHooksToRun(hooks, ["/home/flye/.config/umbriel/kroma.toml"], false).map((h) => h.name)).toEqual([
      "umbriel",
    ]);
    expect(selectHooksToRun(hooks, [], true).map((h) => h.name)).toEqual(["umbriel", "noctalia"]);
    expect(selectHooksToRun(hooks, [], false)).toEqual([]);
  });
});
