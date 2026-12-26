export interface ZedAppConfig {
  readonly extensions: readonly string[];
  readonly settings: {
    readonly icon_theme: string;
    readonly load_direnv: "direct" | "shell_hook";
    readonly restore_on_startup: "none" | "last_session" | "last_workspace" | "launchpad";
    readonly ui_font_size: number;
    readonly buffer_font_size: number;
    readonly telemetry: {
      readonly diagnostics: boolean;
      readonly metrics: boolean;
      readonly anthropic_retention: boolean;
    };
    readonly session: {
      readonly trust_all_worktrees: boolean;
    };
    readonly languages: Readonly<
      Record<
        string,
        {
          readonly language_servers: readonly string[];
        }
      >
    >;
  };
}
