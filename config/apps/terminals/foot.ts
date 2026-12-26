import type { FootAppConfig } from "../../types/terminals.ts";

export const foot = {
  main: { pad: "8x8" },
  scrollback: { lines: 20000 },
  cursor: { style: "block", blink: "no" },
  mouse: { "hide-when-typing": "yes" },
} satisfies FootAppConfig;
