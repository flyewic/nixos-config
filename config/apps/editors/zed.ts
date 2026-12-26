import type { ZedAppConfig } from "../../types/editors.ts";

export const zed = {
  extensions: ["html", "luau", "nix", "toml"],
  settings: {
    icon_theme: "Zed (Default)",
    load_direnv: "shell_hook",
    restore_on_startup: "launchpad",
    ui_font_size: 16,
    buffer_font_size: 15,
    telemetry: {
      diagnostics: false,
      metrics: false,
      anthropic_retention: false,
    },
    session: {
      trust_all_worktrees: true,
    },
    languages: {
      Nix: {
        language_servers: ["nil", "!nixd"],
      },
    },
  },
} satisfies ZedAppConfig;
