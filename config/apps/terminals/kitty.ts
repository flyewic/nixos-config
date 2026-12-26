import type { KittyAppConfig } from "../../types/terminals.ts";

export const kitty = {
  strip_trailing_spaces: "smart",
  scrollback_lines: 20000,
  tab_bar_style: "powerline",
  tab_bar_edge: "top",
  cursor_shape: "block",
  shell_integration: "no-cursor",
  cursor_trail: 1,
  cursor_trail_decay: "0.1 0.2",
  cursor_trail_start_threshold: 2,
} satisfies KittyAppConfig;
