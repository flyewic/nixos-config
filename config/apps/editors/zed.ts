import type { ZedAppConfig } from "../../types/editors.ts";

export default {
  extensions: [
    "dark-discord",
    "dockerfile",
    "env",
    "fish",
    "golangci-lint",
    "html",
    "ini",
    "just",
    "kdl",
    "lua",
    "luau",
    "min-theme",
    "nginx",
    "nix",
    "nu",
    "odin",
    "oxc",
    "proto",
    "sql",
    "ssh-config",
    "toml",
    "typst",
    "wit",
    "zig",
  ],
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
