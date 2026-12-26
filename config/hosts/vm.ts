import type { HostExtras, HostSpec } from "../types/host.ts";

export default {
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

export const extras = {
  vmVariant: {
    memorySize: 8192,
    cores: 8,
    diskSize: 8192,
  },
} satisfies HostExtras;
