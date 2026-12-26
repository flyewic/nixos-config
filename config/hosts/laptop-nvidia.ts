import type { HostExtras, HostSpec } from "../types/host.ts";

export default {
  hostName: "kolbo",
  timeZone: "Europe/Stockholm",
  compositor: "umbriel",
  isLaptop: true,
  hasNvidia: true,
  isPrimeOffload: true,
  keyboard: {
    layout: "se",
    variant: "nodeadkeys",
  },
  displays: {
    "eDP-1": {
      primary: true,
      width: 3072,
      height: 1920,
      refresh: 165.002,
      position: [0, 0],
      scale: 1.5,
      vrr: "always",
    },
  },
} satisfies HostSpec;

export const extras = {
  // lspci on this machine, then convert hex to decimal.
  // NVIDIA AD107M at 01:00.0 -> PCI:1@0:0:0.
  // Intel Iris Xe at 00:02.0 -> PCI:0@0:2:0. Leave amdgpuBusId empty.
  prime: {
    nvidiaBusId: "PCI:1@0:0:0",
    intelBusId: "PCI:0@0:2:0",
    amdgpuBusId: "",
  },
  // Readable boot menu on the 3072x1920 panel.
  limineFontScale: "2x2",
  // Drop refresh rate to 60 Hz on low battery (<= 10%), restoring the
  // previous profile (60hz or 165hz) once back on AC or above 10%.
  lowBatteryKanshiProfile: "60hz",
  // Offload rigg-launched games onto the NVIDIA dGPU while keeping the
  // desktop session pinned to the Intel iGPU (use `-prime` to stay on iGPU).
  rigg: {
    defaultProfiles: ["base", "prime"],
    profiles: {
      prime: {
        unsetEnv: [
          "VK_DRIVER_FILES",
          "VK_ICD_FILENAMES",
          "__EGL_VENDOR_LIBRARY_FILENAMES",
        ],
        env: {
          __NV_PRIME_RENDER_OFFLOAD: "1",
          __NV_PRIME_RENDER_OFFLOAD_PROVIDER: "NVIDIA-G0",
          __GLX_VENDOR_LIBRARY_NAME: "nvidia",
          __VK_LAYER_NV_optimus: "NVIDIA_only",
        },
      },
    },
  },
  kanshiConfig: [
    "profile 165hz {",
    '  output "California Institute of Technology 0x1418 *" enable mode 3072x1920@165.002Hz position 0,0 scale 1.5 adaptive_sync on',
    "}",
    "",
    "profile 60hz {",
    '  output "California Institute of Technology 0x1418 *" enable mode 3072x1920@60.001Hz position 0,0 scale 1.5 adaptive_sync on',
    "}",
    "",
  ].join("\n"),
} satisfies HostExtras;
