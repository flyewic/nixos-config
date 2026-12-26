import type { GhosttyAppConfig } from "../../types/terminals.ts";

export const ghostty = {
  keybind: ["ctrl+z=close_surface", "ctrl+n=new_split:right", "ctrl+d=ignore"],
  "background-blur": true,
  "window-height": 50,
  "window-width": 130,
} satisfies GhosttyAppConfig;
