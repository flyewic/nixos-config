import type { CoreConfig } from "../types/core.ts";
import { keymaps } from "./keymaps.ts";
import { theme } from "./theme.ts";

export const core = {
  keymaps,
  theme,
} satisfies CoreConfig;
