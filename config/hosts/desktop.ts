import type { HostSpec } from "../types/host.ts";

export const desktop = {
  hostName: "bropor",
  timeZone: "Europe/Stockholm",
  compositor: "umbriel",
  hasNvidia: true,
} satisfies HostSpec;
