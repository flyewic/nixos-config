import type { HostSpec } from "../types/host.ts";

export const laptopNvidia = {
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
