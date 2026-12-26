import type { NoctaliaAppConfig } from "../../types/desktop.ts";

export const noctalia = {
  shell: {
    setup_wizard_enabled: false,
  },
  idle: {
    behavior: {
      lock: {
        enabled: true,
        action: "lock",
        timeout: 600,
      },
      "screen-off": {
        enabled: true,
        action: "screen_off",
        timeout: 660,
      },
      "lock-and-suspend": {
        enabled: true,
        action: "lock_and_suspend",
        timeout: 900,
      },
    },
  },
  wallpaper: {
    enabled: true,
    fill_mode: "crop",
    directory: "~/Pictures/Wallpapers",
  },
  bar: {
    endBeforePlugins: ["media", "tray", "notifications", "clipboard", "network", "bluetooth"],
    endAfterPlugins: ["volume", "brightness", "battery", "control-center", "session"],
  },
} satisfies NoctaliaAppConfig;
