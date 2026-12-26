import type { ThemeConfig } from "../types/core.ts";

export default {
  name: "dark-discord",
  polarity: "dark",
  fonts: {
    monospace: {
      name: "JetBrainsMono Nerd Font",
    },
    sizes: {
      terminal: 13,
    },
  },
  cursor: {
    name: "Bibata-Modern-Classic",
    size: 24,
  },
  greeter: {
    hideLogo: true,
  },
} satisfies ThemeConfig;
