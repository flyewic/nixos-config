import type { RiggAppConfig } from "../../types/gaming.ts";

export const rigg = {
  savesDir: "/var/games/saves",
  enableBuiltInFixes: true,
  enableSteamCompatTool: true,
  wireSteamCompatTools: true,
  defaultProfiles: ["base"],
  defaultRunner: "ge",
  runnerDescription: "GE-Proton (nixpkgs)",
  profiles: {
    base: {
      systemdScope: true,
    },
    hud: {
      mangohud: true,
    },
    hdr: {
      gamescope: {
        enabled: true,
        hdr: true,
      },
    },
    competitive: {
      gamescope: {
        enabled: true,
        extraArgs: ["--immediate-flips"],
      },
    },
  },
} satisfies RiggAppConfig;
