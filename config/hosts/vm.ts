import type { HostSpec } from "../types/host.ts";

export const vm = {
  hostName: "nixos-vm",
  compositor: "umbriel",
  isVm: true,
  umbriel: {
    modKey: "Alt",
    hardwareCursor: false,
  },
  niri: {
    modKey: "Alt",
    disableCursorPlane: true,
  },
  hyprland: {
    mod: "ALT",
    monitor: `hl.monitor({
    output = "",
    mode = "1920x1080@60",
    position = "auto",
    scale = 1,
})
`,
  },
} satisfies HostSpec;
