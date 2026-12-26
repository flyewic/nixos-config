import type { HostSpec } from "../types/host.ts";

export const laptop = {
  hostName: "TODO_LAPTOP_HOSTNAME",
  compositor: "umbriel",
  isLaptop: true,
  keyboard: {
    layout: "se",
    variant: "nodeadkeys",
  },
} satisfies HostSpec;
