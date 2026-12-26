// Auto-generated from hjem + hjem-rum + kroma + chord + nix-splice + nix-agents + rigg via `malm run gen-types`.
// Do not edit by hand.

export type HjemUserConfig = {
  readonly agents?: {
    /** Automatically scan installed system and user packages at build time for `share/skills/**\/SKILL.md` and `share/*\/skills/*\/SKILL.md` directories (zero IFD). */
    readonly autoCollectSkills?: boolean;
    /** Auto-enable harnesses whose packages are present in user packages (explicit `harnesses.<name>.enable` always wins). */
    readonly autoDetect?: boolean;
    readonly builtinSkills?: {
      readonly nixAgents?: {
        /** Install the built-in `nix-agents` skill reminding agents to edit your Nix config instead of mutating generated harness files in `$HOME`. */
        readonly enable?: boolean;
      };
    };
    /** Skills generated at build time by running a CLI command (e.g. `tool --skill`) into `SKILL.md`. */
    readonly commandSkills?: Readonly<Record<string, {
      /** Arguments passed to `package`'s executable. */
      readonly args?: readonly unknown[];
      /** Custom shell command printing `SKILL.md` to stdout (overrides `package`/`args`). */
      readonly command?: string | null;
      /** Optional YAML frontmatter description prepended when stdout does not already start with `---`. */
      readonly description?: string | null;
      /** Package providing the executable to invoke (via `lib.getExe`). */
      readonly package?: unknown;
    }>>;
    /** Named slash commands/prompts (paths, derivations, or markdown strings) projected into harnesses that support them. */
    readonly commands?: Readonly<Record<string, string | unknown | string>>;
    /** Enable nix-agents resource projection. */
    readonly enable?: boolean;
    readonly harnesses?: {
      /** Configuration for the amp agent harness. */
      readonly amp?: {
        /** Project declared agent resources into amp. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for amp. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for amp. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for amp. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for amp. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for amp. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into amp's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the antigravity agent harness. */
      readonly antigravity?: {
        /** Project declared agent resources into antigravity. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for antigravity. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for antigravity. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for antigravity. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for antigravity. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for antigravity. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into antigravity's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the claude agent harness. */
      readonly claude?: {
        /** Project declared agent resources into claude. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for claude. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for claude. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for claude. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for claude. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for claude. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into claude's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the codex agent harness. */
      readonly codex?: {
        /** Project declared agent resources into codex. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for codex. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for codex. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for codex. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for codex. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for codex. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into codex's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the cursor agent harness. */
      readonly cursor?: {
        /** Project declared agent resources into cursor. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for cursor. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for cursor. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for cursor. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for cursor. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for cursor. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into cursor's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the gemini agent harness. */
      readonly gemini?: {
        /** Project declared agent resources into gemini. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for gemini. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for gemini. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for gemini. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for gemini. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for gemini. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into gemini's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the grok agent harness. */
      readonly grok?: {
        /** Project declared agent resources into grok. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for grok. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for grok. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for grok. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for grok. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for grok. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into grok's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the kiro agent harness. */
      readonly kiro?: {
        /** Project declared agent resources into kiro. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for kiro. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for kiro. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for kiro. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for kiro. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for kiro. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into kiro's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the omp agent harness. */
      readonly omp?: {
        /** Project declared agent resources into omp. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for omp. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for omp. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for omp. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for omp. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for omp. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into omp's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the opencode agent harness. */
      readonly opencode?: {
        /** Project declared agent resources into opencode. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for opencode. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for opencode. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for opencode. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for opencode. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for opencode. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into opencode's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the pi agent harness. */
      readonly pi?: {
        /** Project declared agent resources into pi. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for pi. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for pi. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for pi. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for pi. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for pi. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into pi's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      /** Configuration for the windsurf agent harness. */
      readonly windsurf?: {
        /** Project declared agent resources into windsurf. */
        readonly enable?: boolean;
        /** Additional slash commands/prompts only for windsurf. */
        readonly extraCommands?: Readonly<Record<string, unknown>>;
        /** Additional or overriding MCP servers for windsurf. */
        readonly extraMcpServers?: Readonly<Record<string, unknown>>;
        /** Additional steering/rule files appended only for windsurf. */
        readonly extraRules?: readonly unknown[];
        /** Additional packages scanned for `SKILL.md` directories only for windsurf. */
        readonly extraSkillPackages?: readonly unknown[];
        /** Additional skill directories linked only for windsurf. */
        readonly extraSkills?: Readonly<Record<string, unknown>>;
        /** Copy mutable settings files instead of symlinking in Hjem (`type = "copy"`). Ignored by Home Manager. */
        readonly mutableSettings?: boolean;
        /** Harness-specific settings merged into windsurf's config file. */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
    };
    /** Global MCP server definitions projected into every enabled harness that supports declarative MCP config. */
    readonly mcpServers?: Readonly<Record<string, {
      /** Arguments passed to `command`. */
      readonly args?: readonly unknown[];
      /** Executable for a local stdio MCP server. */
      readonly command?: string | null;
      /** Keep the server declared but disabled. */
      readonly disabled?: boolean;
      /** Environment variables passed to the MCP server. */
      readonly env?: Readonly<Record<string, unknown>>;
      /** HTTP headers for a remote MCP server. */
      readonly headers?: Readonly<Record<string, unknown>>;
      /** Endpoint URL for a remote HTTP/SSE MCP server. */
      readonly url?: string | null;
    }>>;
    /** Global steering/instruction files (paths, derivations, strings, or `{ path | text }`) concatenated into each enabled harness's rules file. */
    readonly rules?: readonly unknown[];
    /** Also link shared skills into `~/.agents/skills` when any harness is enabled. */
    readonly sharedSkills?: boolean;
    /** Packages scanned at build time for `share/skills/**\/SKILL.md` and `share/*\/skills/*\/SKILL.md` directories, merged with `agents.skills` (explicit `agents.skills` wins on name conflicts). */
    readonly skillPackages?: readonly unknown[];
    /** Named skill directories (each containing `SKILL.md`) projected into every enabled harness. */
    readonly skills?: Readonly<Record<string, string | unknown | string>>;
  };
  readonly chord?: {
    /** Automatically enable targets whose host/user programs are enabled. */
    readonly autoEnable?: boolean;
    /** User-defined app targets rendered from `chord.{editor,terminal,wm,modKey}` into `$XDG_CONFIG_HOME` or `$HOME`. */
    readonly customTargets?: Readonly<Record<string, {
      /** Whether to emit this custom target's file. */
      readonly enable?: boolean;
      /** Destination path relative to `$HOME` (mutually exclusive with `xdgConfigFile`). */
      readonly homeFile?: string | null;
      /** Write as a mutable copy (`type = "copy"`) in Hjem instead of a store symlink. */
      readonly mutable?: boolean;
      /** Function `{ editor, terminal, wm, modKey, lib, pkgs, chordLib } -> string` producing the file content. */
      readonly render: unknown;
      /** Destination path relative to `$XDG_CONFIG_HOME` (mutually exclusive with `homeFile`). */
      readonly xdgConfigFile?: string | null;
    }>>;
    readonly editor?: {
      /** LSP code actions / quick fix. */
      readonly codeAction?: string | readonly string[] | null;
      /** Open command palette. */
      readonly commandPalette?: string | readonly string[] | null;
      /** Toggle line comment. */
      readonly commentLine?: string | readonly string[] | null;
      /** Find in current file. */
      readonly find?: string | readonly string[] | null;
      /** LSP find references. */
      readonly findReferences?: string | readonly string[] | null;
      /** Format current document. */
      readonly format?: string | readonly string[] | null;
      /** LSP go to definition. */
      readonly gotoDefinition?: string | readonly string[] | null;
      /** Open document symbol outline / picker. */
      readonly gotoSymbol?: string | readonly string[] | null;
      /** Open LSP hover popup. */
      readonly hover?: string | readonly string[] | null;
      /** Jump to next diagnostic. */
      readonly nextDiagnostic?: string | readonly string[] | null;
      /** Jump to end of paragraph / next paragraph. */
      readonly paragraphDown?: string | readonly string[] | null;
      /** Jump to start of paragraph / previous paragraph. */
      readonly paragraphUp?: string | readonly string[] | null;
      /** Jump to previous diagnostic. */
      readonly prevDiagnostic?: string | readonly string[] | null;
      /** Quick open file picker. */
      readonly quickOpen?: string | readonly string[] | null;
      /** LSP rename symbol. */
      readonly rename?: string | readonly string[] | null;
      /** Find and replace in current file. */
      readonly replace?: string | readonly string[] | null;
      /** Save current buffer. */
      readonly save?: string | readonly string[] | null;
      /** Search across project. */
      readonly searchProject?: string | readonly string[] | null;
      /** Select to end of paragraph / next paragraph. */
      readonly selectParagraphDown?: string | readonly string[] | null;
      /** Select to start of paragraph / previous paragraph. */
      readonly selectParagraphUp?: string | readonly string[] | null;
      /** Split editor pane down. */
      readonly splitDown?: string | readonly string[] | null;
      /** Split editor pane right. */
      readonly splitRight?: string | readonly string[] | null;
      /** Close active editor tab / buffer. */
      readonly tabClose?: string | readonly string[] | null;
      /** Next editor tab / buffer. */
      readonly tabNext?: string | readonly string[] | null;
      /** Previous editor tab / buffer. */
      readonly tabPrev?: string | readonly string[] | null;
      /** Toggle left sidebar / explorer dock. */
      readonly toggleSidebar?: string | readonly string[] | null;
      /** Toggle integrated terminal. */
      readonly toggleTerminal?: string | readonly string[] | null;
    };
    /** Whether to enable chord declarative cross-app keymaps. */
    readonly enable?: boolean;
    /** Physical modifier key bound to `mod` in WM keybindings. */
    readonly modKey?: "super" | "alt";
    readonly targets?: {
      readonly alacritty?: {
        /** Project `chord.terminal` into `rum.programs.alacritty.settings.keyboard.bindings`. */
        readonly enable?: boolean;
        /** Additional Alacritty keyboard binding tables. */
        readonly extraBindings?: readonly unknown[];
      };
      readonly foot?: {
        /** Project `chord.terminal` into `rum.programs.foot.settings.key-bindings`. */
        readonly enable?: boolean;
        /** Additional Foot `action = chord` bindings. */
        readonly extraBindings?: Readonly<Record<string, string>>;
      };
      readonly ghostty?: {
        /** Project `chord.terminal` into `rum.programs.ghostty.settings.keybind`. */
        readonly enable?: boolean;
        /** Additional native Ghostty keybind strings. */
        readonly extraBindings?: readonly string[];
      };
      readonly helix?: {
        /** Project `chord.editor` into `rum.programs.helix.settings.keys`. */
        readonly enable?: boolean;
        /** Additional Helix normal-mode bindings. */
        readonly extraNormal?: Readonly<Record<string, unknown>>;
      };
      readonly herdr?: {
        /** Whether to enable projecting `chord.terminal` into `$XDG_CONFIG_HOME/herdr-app/keys.json`. */
        readonly enable?: boolean;
        /** Additional canonical-chord -> herdr global action entries. */
        readonly extraGlobal?: Readonly<Record<string, string>>;
        /** Additional canonical-chord -> herdr terminal action entries. */
        readonly extraTerminal?: Readonly<Record<string, string>>;
      };
      readonly kitty?: {
        /** Project `chord.terminal` into `rum.programs.kitty.settings.map`. */
        readonly enable?: boolean;
        /** Additional Kitty `chord = action` bindings. */
        readonly extraBindings?: Readonly<Record<string, string>>;
      };
      readonly river?: {
        /** Whether to enable projecting `chord.wm` into `$XDG_CONFIG_HOME/river/chord.sh`. */
        readonly enable?: boolean;
      };
      readonly splice?: {
        /** Expose `config.chord.vars` as `splice.vars.chord` when `nix-splice` is loaded. */
        readonly enable?: boolean;
      };
      readonly umbriel?: {
        /** Whether to enable projecting `chord.wm` into `$XDG_CONFIG_HOME/umbriel/chord.toml`. */
        readonly enable?: boolean;
      };
      readonly vscode?: {
        /** Whether to enable projecting `chord.editor` into `$XDG_CONFIG_HOME/Code/User/keybindings.json`. */
        readonly enable?: boolean;
        /** Additional native VS Code keybinding entries. */
        readonly extraBindings?: readonly unknown[];
      };
      readonly zed?: {
        /** Project `chord.editor` into `rum.programs.zed.keymap`. */
        readonly enable?: boolean;
        /** Additional native Zed keymap entries appended after chord bindings. */
        readonly extraBindings?: readonly unknown[];
      };
      readonly zellij?: {
        /** Whether to enable projecting `chord.terminal` into `$XDG_CONFIG_HOME/zellij/chord.kdl`. */
        readonly enable?: boolean;
      };
    };
    readonly terminal?: {
      /** Clear terminal scrollback. */
      readonly clearScrollback?: string | readonly string[] | null;
      /** Copy terminal selection. */
      readonly copy?: string | readonly string[] | null;
      /** Focus pane below. */
      readonly focusDown?: string | readonly string[] | null;
      /** Focus pane to the left. */
      readonly focusLeft?: string | readonly string[] | null;
      /** Focus pane to the right. */
      readonly focusRight?: string | readonly string[] | null;
      /** Focus pane above. */
      readonly focusUp?: string | readonly string[] | null;
      /** Open new terminal window. */
      readonly newWindow?: string | readonly string[] | null;
      /** Close focused pane. */
      readonly paneClose?: string | readonly string[] | null;
      /** Swap pane down. */
      readonly paneSwapDown?: string | readonly string[] | null;
      /** Swap pane left. */
      readonly paneSwapLeft?: string | readonly string[] | null;
      /** Swap pane right. */
      readonly paneSwapRight?: string | readonly string[] | null;
      /** Swap pane up. */
      readonly paneSwapUp?: string | readonly string[] | null;
      /** Toggle pane zoom. */
      readonly paneZoom?: string | readonly string[] | null;
      /** Paste from clipboard. */
      readonly paste?: string | readonly string[] | null;
      /** Scroll terminal down one page. */
      readonly scrollPageDown?: string | readonly string[] | null;
      /** Scroll terminal up one page. */
      readonly scrollPageUp?: string | readonly string[] | null;
      /** Search terminal scrollback. */
      readonly search?: string | readonly string[] | null;
      /** Split pane downward. */
      readonly splitDown?: string | readonly string[] | null;
      /** Split pane to the right. */
      readonly splitRight?: string | readonly string[] | null;
      /** Close current terminal tab. */
      readonly tabClose?: string | readonly string[] | null;
      /** Open new terminal tab. */
      readonly tabNew?: string | readonly string[] | null;
      /** Switch to next terminal tab. */
      readonly tabNext?: string | readonly string[] | null;
      /** Switch to previous terminal tab. */
      readonly tabPrev?: string | readonly string[] | null;
      /** Increase terminal font size. */
      readonly zoomIn?: string | readonly string[] | null;
      /** Decrease terminal font size. */
      readonly zoomOut?: string | readonly string[] | null;
      /** Reset terminal font size. */
      readonly zoomReset?: string | readonly string[] | null;
    };
    readonly wm?: {
      /** Close focused window. */
      readonly closeWindow?: string | readonly string[] | null;
      /** Custom spawn commands shared across compositors. */
      readonly exec?: readonly ({
        /** Command and arguments to spawn. */
        readonly cmd: unknown;
        /** Optional human-readable label (used by Niri hotkey overlay, etc.). */
        readonly desc?: unknown;
        /** Canonical chord string (or list of alias chords). */
        readonly key: unknown;
        /** Allow triggering while screen is locked (e.g. audio/brightness keys). */
        readonly locked?: unknown;
        /** Allow key repeat when held down. */
        readonly repeat?: unknown;
      })[];
      /** Focus window down. */
      readonly focusDown?: string | readonly string[] | null;
      /** Focus window/column left. */
      readonly focusLeft?: string | readonly string[] | null;
      /** Focus monitor down. */
      readonly focusMonitorDown?: string | readonly string[] | null;
      /** Focus monitor left. */
      readonly focusMonitorLeft?: string | readonly string[] | null;
      /** Focus monitor right. */
      readonly focusMonitorRight?: string | readonly string[] | null;
      /** Focus monitor up. */
      readonly focusMonitorUp?: string | readonly string[] | null;
      /** Focus window/column right. */
      readonly focusRight?: string | readonly string[] | null;
      /** Focus window up. */
      readonly focusUp?: string | readonly string[] | null;
      /** Toggle fullscreen window. */
      readonly fullscreen?: string | readonly string[] | null;
      /** Toggle maximize window / column. */
      readonly maximize?: string | readonly string[] | null;
      /** Move window down. */
      readonly moveDown?: string | readonly string[] | null;
      /** Move window/column left. */
      readonly moveLeft?: string | readonly string[] | null;
      /** Move window/column right. */
      readonly moveRight?: string | readonly string[] | null;
      /** Move window/column to monitor down. */
      readonly moveToMonitorDown?: string | readonly string[] | null;
      /** Move window/column to monitor left. */
      readonly moveToMonitorLeft?: string | readonly string[] | null;
      /** Move window/column to monitor right. */
      readonly moveToMonitorRight?: string | readonly string[] | null;
      /** Move window/column to monitor up. */
      readonly moveToMonitorUp?: string | readonly string[] | null;
      /** Move window/column to next workspace. */
      readonly moveToWorkspaceNext?: string | readonly string[] | null;
      /** Move window/column to previous workspace. */
      readonly moveToWorkspacePrev?: string | readonly string[] | null;
      /** Move window up. */
      readonly moveUp?: string | readonly string[] | null;
      /** Toggle compositor overview. */
      readonly overview?: string | readonly string[] | null;
      /** Quit compositor session. */
      readonly quit?: string | readonly string[] | null;
      /** Toggle floating window. */
      readonly toggleFloat?: string | readonly string[] | null;
      /** Switch to next workspace. */
      readonly workspaceNext?: string | readonly string[] | null;
      /** Switch to previous workspace. */
      readonly workspacePrev?: string | readonly string[] | null;
    };
  };
  /**
   * The default override behaviour for files managed by Hjem for a
   * particular user.
   *
   * A top level option exists under the Hjem module option
   * {option}`hjem.clobberByDefault`. Per-file behaviour can be modified
   * with {option}`hjem.users.<username>.files.<path>.clobber`.
   */
  readonly clobberFiles: boolean;
  /**
   * The home directory for the user, to which files configured in
   * {option}`hjem.users.<username>.files` will be relative to by default.
   */
  readonly directory: string;
  /** Whether to enable home management for this user. */
  readonly enable?: boolean;
  readonly environment?: {
    /**
     * A POSIX compliant shell script containing the user session variables needed to bootstrap the session.
     *
     * As there is no reliable and agnostic way of setting session variables, Hjem's
     * environment module does nothing by itself. Rather, it provides a POSIX compliant shell script
     * that needs to be sourced where needed.
     */
    readonly loadEnv: string;
    /**
     * A set of environment variables used in the user environment.
     * If a list of strings is used, they will be concatenated with colon
     * characters.
     */
    readonly sessionVariables?: Readonly<Record<string, unknown | string | string | null>>;
  };
  /**
   * A list of paths/packages that should be included in the system closure
   * but generally not visible to users.
   *
   * On NixOS these paths are forwarded to {option}`system.extraDependencies`.
   * On nix-darwin, which has no equivalent host option, the paths are pinned
   * to the system closure by listing them in `/etc/hjem/extra-dependencies`.
   */
  readonly extraDependencies?: readonly unknown[];
  /** Hjem-managed files. */
  readonly files?: Readonly<Record<string, {
    /**
     * Whether to "clobber" existing target paths.
     *
     * - If using the **systemd-tmpfiles** hook (Linux only), tmpfile rules
     *   will be constructed with `L+` (*re*create) instead of `L`
     *   (create) type while this is set to `true`.
     */
    readonly clobber?: boolean;
    /** Whether to enable creation of this file. */
    readonly enable?: boolean;
    /** Whether to set the execute bit on the target file. */
    readonly executable?: boolean;
    /**
     * Function that when applied to `value` will create the `source` or `text` of the file.
     *
     * Detection is automatic, as we check if the `generator` generates a derivation or a string after applying to `value`.
     */
    readonly generator?: readonly unknown[];
    /** Group ID to set as owner on the target path. */
    readonly gid?: number | null;
    /** Permissions (in octal) to set on the target path. */
    readonly permissions?: string | null;
    /** Path of the source file or directory. */
    readonly source?: string | null;
    /** Path to target file relative to `/home/user`. */
    readonly target: string;
    /** Text of the file. */
    readonly text?: string | null;
    /** Type of path to create. */
    readonly type?: "symlink" | "copy" | "delete" | "directory" | "modify";
    /** User ID to set as owner on the target path. */
    readonly uid?: number | null;
    /** Value passed to the `generator`. */
    readonly value?: Readonly<Record<string, unknown>> | null;
  }>>;
  readonly kroma?: {
    readonly ansi?: {
      /** Overrides for bright ANSI terminal colors (black..white). */
      readonly bright?: Readonly<Record<string, string>>;
      /** Overrides for normal ANSI terminal colors (black..white). */
      readonly normal?: Readonly<Record<string, string>>;
    };
    /** Automatically enable targets for detected programs and toolkits. */
    readonly autoEnable?: boolean;
    readonly cursor?: {
      /** Cursor theme name. */
      readonly name?: string | null;
      /** Package providing the cursor theme. */
      readonly package?: unknown;
      /** Cursor size in px. */
      readonly size?: number;
    };
    /** Whether to enable kroma declarative theming. */
    readonly enable?: boolean;
    readonly fonts?: {
      /** Emoji font. */
      readonly emoji?: {
        /** Font family name. */
        readonly name?: string | null;
        /** Package providing this font. */
        readonly package?: unknown;
      };
      /** Monospace font. */
      readonly monospace?: {
        /** Font family name. */
        readonly name?: string | null;
        /** Package providing this font. */
        readonly package?: unknown;
      };
      /** Sans-serif UI font. */
      readonly sansSerif?: {
        /** Font family name. */
        readonly name?: string | null;
        /** Package providing this font. */
        readonly package?: unknown;
      };
      /** Serif font. */
      readonly serif?: {
        /** Font family name. */
        readonly name?: string | null;
        /** Package providing this font. */
        readonly package?: unknown;
      };
      readonly sizes?: {
        /** GUI application font size in pt. */
        readonly applications?: number;
        /** Desktop shell / bar font size in pt. */
        readonly desktop?: number;
        /** Popup / notification font size in pt. */
        readonly popups?: number;
        /** Terminal font size in pt. */
        readonly terminal?: number;
      };
    };
    readonly icons?: {
      /** Resolved icon theme for the active polarity, falling back to the other polarity when only one is set. */
      readonly active: string | null;
      /** Icon theme name used in dark polarity. */
      readonly dark?: string | null;
      /** Icon theme name used in light polarity. */
      readonly light?: string | null;
      /** Package providing the icon theme. */
      readonly package?: unknown;
    };
    /** Install configured font, icon, and cursor packages into Hjem `packages` (automatically defaulted to `false` when forwarded from NixOS, which already installs them system-wide). */
    readonly installPackages?: boolean;
    /** Theme slug used for named theme files (Noctalia palette, Ghostty, btop, Zed, qtct). */
    readonly name?: string;
    readonly opacity?: {
      /** Desktop surface opacity (0.0 to 1.0). */
      readonly desktop?: unknown;
      /** Popup and launcher opacity (0.0 to 1.0). */
      readonly popups?: unknown;
      /** Terminal background opacity (0.0 to 1.0). */
      readonly terminal?: unknown;
    };
    /** Normalized palette computed from `kroma.scheme`, `polarity`, `semantic`, and `ansi`. */
    readonly palette: unknown;
    /** Theme polarity (dark or light). Defaults to the scheme's `polarity` / `variant` (including base16 YAML files). */
    readonly polarity?: "dark" | "light";
    /** Render a string containing `@kroma:` markers using `config.kroma.vars`. */
    readonly render: unknown;
    /** Recursively render a directory of `@kroma:` template files into `{ relPath = text; }`. */
    readonly renderDir: unknown;
    /** Recursively render a directory of `@kroma:` template files with extra vars. */
    readonly renderDirWith: unknown;
    /** Read and render a file containing `@kroma:` markers using `config.kroma.vars`. */
    readonly renderFile: unknown;
    /** Read and render a file containing `@kroma:` markers with extra vars. */
    readonly renderFileWith: unknown;
    /** Render a string containing `@kroma:` markers with extra vars merged over `config.kroma.vars`. */
    readonly renderWith: unknown;
    /** Base16 color scheme attrset (e.g. `kroma.lib.palettes.dark-discord`) or path to a base16 YAML file. */
    readonly scheme?: string | Readonly<Record<string, unknown>> | null;
    /** Overrides for derived semantic color roles (e.g. `surfaceContainer`, `accent`, `border`). */
    readonly semantic?: Readonly<Record<string, string>>;
    readonly targets?: {
      readonly alacritty?: {
        /** Theme `rum.programs.alacritty` (colors, font, and opacity). */
        readonly enable?: boolean;
      };
      readonly btop?: {
        /** Install a btop theme at `$XDG_CONFIG_HOME/btop/themes/<name>.theme`. Opt-in because Hjem cannot detect whether btop is installed. */
        readonly enable?: boolean;
      };
      readonly foot?: {
        /** Theme `rum.programs.foot` (colors, initial-color-theme, and monospace font) for foot 1.28+. */
        readonly enable?: boolean;
      };
      readonly fuzzel?: {
        /** Theme `rum.programs.fuzzel` (colors, font, and icon theme). */
        readonly enable?: boolean;
      };
      readonly ghostty?: {
        /** Theme `rum.programs.ghostty` via `themes.<name>` plus font and opacity defaults. */
        readonly enable?: boolean;
      };
      readonly gtk?: {
        /** Theme GTK3 (adw-gtk3) and GTK4 (libadwaita) via `xdg.config.files` (or merges into `rum.misc.gtk` if you explicitly enabled it). */
        readonly enable?: boolean;
        /** Extra CSS appended to `gtk-3.0/gtk.css` and `gtk-4.0/gtk.css`. */
        readonly extraCss?: string;
        /** Override GTK3 theme name (defaults to `adw-gtk3-dark` or `adw-gtk3`). */
        readonly themeName?: string | null;
        /** GTK3 theme package to install (automatically nulled when NixOS `kroma.targets.gtk` already installed it). */
        readonly themePackage?: unknown;
      };
      readonly herdr?: {
        /** Install a copied Herdr theme JSON at `$XDG_CONFIG_HOME/herdr-app/themes/<name>.json`. */
        readonly enable?: boolean;
      };
      readonly kde?: {
        /** Install a KDE KColorScheme (`color-schemes/<name>.colors` + `kdeglobals`) so KF6/KDE apps like Kate, Haruna, and KDE Connect follow kroma. */
        readonly enable?: boolean;
        /** Write `$XDG_CONFIG_HOME/kdeglobals` with the kroma color scheme (disable if Plasma manages `kdeglobals`). */
        readonly manageKdeglobals?: boolean;
      };
      readonly kitty?: {
        /** Theme `rum.programs.kitty` (colors, font, and opacity). */
        readonly enable?: boolean;
      };
      readonly luciole?: {
        /** Install a Luciole 28-role color palette at `$XDG_CONFIG_HOME/luciole/colors.toml`. */
        readonly enable?: boolean;
        /** Generated Luciole `colors.toml` derivation. */
        readonly paletteFile: unknown;
      };
      readonly micro?: {
        /** Install a Micro editor colorscheme at `$XDG_CONFIG_HOME/micro/colorschemes/<name>.micro`. */
        readonly enable?: boolean;
      };
      readonly noctalia?: {
        /** Install a Noctalia v5 Format 2 custom palette JSON at `$XDG_CONFIG_HOME/noctalia/palettes/<name>.json`. Opt-in unless `manageConfig = true`, so non-Noctalia desktops stay untouched. */
        readonly enable?: boolean;
        /** Extra TOML settings merged into `noctalia/config.toml` when `manageConfig = true`. */
        readonly extraConfig?: unknown | readonly unknown[];
        /** Also write `$XDG_CONFIG_HOME/noctalia/config.toml` selecting this custom palette. Off by default so kroma never clobbers your Noctalia config. */
        readonly manageConfig?: boolean;
        /** Generated Noctalia Format 2 palette attrset. */
        readonly palette: unknown;
        /** Generated Noctalia Format 2 palette JSON derivation (usable in `restartTriggers`). */
        readonly paletteFile: unknown;
      };
      readonly qt?: {
        /** Generate `qt5ct` and `qt6ct` configs and custom 21-role QPalette color schemes. */
        readonly enable?: boolean;
        /** Qt standard dialog integration. */
        readonly standardDialogs?: "default" | "gtk2" | "gtk3" | "kde" | "xdgdesktopportal";
        /** Qt widget style set in `qt5ct.conf` and `qt6ct.conf`. */
        readonly style?: string;
      };
      readonly splice?: {
        /** Expose `config.kroma.vars` as `splice.vars.kroma` when `nix-splice` is loaded. */
        readonly enable?: boolean;
      };
      readonly starship?: {
        /** Register a kroma color palette in `rum.programs.starship.settings.palettes`. */
        readonly enable?: boolean;
      };
      readonly umbriel?: {
        /** Write Umbriel colors to `$XDG_CONFIG_HOME/umbriel/<fileName>` (include via `[include.optional] files = ["kroma.toml"]`). */
        readonly enable?: boolean;
        /** Filename under `$XDG_CONFIG_HOME/umbriel/` to write the generated theme to. */
        readonly fileName?: string;
        /** Generated Umbriel theme TOML derivation (usable in `reloadTriggers`). */
        readonly themeFile: unknown;
      };
      readonly yazi?: {
        /** Theme `rum.programs.yazi` via `rum.programs.yazi.theme`. */
        readonly enable?: boolean;
      };
      readonly zed?: {
        /** Theme `rum.programs.zed` via `themes.<name>` and `settings.theme`. */
        readonly enable?: boolean;
      };
    };
    readonly templates?: {
      /** Template files using `@kroma:` markers rendered into `files.<name>.source` (`$HOME`-relative). */
      readonly files?: Readonly<Record<string, {
        /** Preserve `@kroma:` comment markers in the rendered output. */
        readonly keepMarkers?: unknown;
        /** Path to a `@kroma:` template file. */
        readonly source: unknown;
        /** Fail evaluation when a non-optional `@kroma:` token is missing. */
        readonly strict?: unknown;
        /** Extra variables merged over `config.kroma.vars`. */
        readonly vars?: unknown;
      }>>;
      /** Template directories using `@kroma:` markers recursively rendered into `xdg.config.files`. */
      readonly xdgConfigDirs?: Readonly<Record<string, {
        /** Predicate on relative paths to include. */
        readonly filter?: unknown;
        /** Preserve `@kroma:` comment markers in the rendered output. */
        readonly keepMarkers?: unknown;
        /** Path to a directory of `@kroma:` template files. */
        readonly source: unknown;
        /** Fail evaluation when a non-optional `@kroma:` token is missing. */
        readonly strict?: unknown;
        /** Extra variables merged over `config.kroma.vars`. */
        readonly vars?: unknown;
      }>>;
      /** Template files using `@kroma:` markers rendered into `xdg.config.files.<name>.source`. */
      readonly xdgConfigFiles?: Readonly<Record<string, {
        /** Preserve `@kroma:` comment markers in the rendered output. */
        readonly keepMarkers?: unknown;
        /** Path to a `@kroma:` template file. */
        readonly source: unknown;
        /** Fail evaluation when a non-optional `@kroma:` token is missing. */
        readonly strict?: unknown;
        /** Extra variables merged over `config.kroma.vars`. */
        readonly vars?: unknown;
      }>>;
    };
    /** Template variable attrset exposed to `@kroma:` templates and `nix-splice`. */
    readonly vars: unknown;
  };
  /** Packages to install for this user. */
  readonly packages?: readonly unknown[];
  readonly programs?: {
    readonly rigg?: {
      /** The rigg Steam compatibility tool package wrapping `programs.rigg.package`. */
      readonly compatPackage?: unknown;
      /** Profiles enabled automatically on this host (`[]` clears lower layers). */
      readonly defaultProfiles?: readonly string[] | null;
      /** Default runner name from `runners` (or absolute path, or `"native"`) used by `rigg steam-compat`. */
      readonly defaultRunner?: string | null;
      readonly display?: {
        /** Whether the host primary display supports HDR. */
        readonly hdr?: boolean | null;
        /** Host primary display height in pixels. */
        readonly height?: number | null;
        /** Host primary display refresh rate in Hz. */
        readonly refresh?: number | null;
        /** Host primary display width in pixels. */
        readonly width?: number | null;
      };
      /** Whether to enable rigg user configuration via hjem. */
      readonly enable?: boolean;
      /** Include rigg's committed `fixes/*.toml` game recipes as lowest-precedence defaults (user `games` entries always override them). */
      readonly enableBuiltInFixes?: boolean;
      /** Also symlink `rigg` itself into ~/.local/share/Steam/compatibilitytools.d/rigg (leave false if NixOS module already wires it). */
      readonly enableSteamCompatTool?: boolean;
      /** Per-game launch rules and overrides. */
      readonly games?: Readonly<Record<string, {
        /** Default arguments passed to `exe` in direct mode. */
        readonly args?: unknown;
        /** Companion apps (trainers, mod managers, helpers) for this game. */
        readonly companions?: unknown;
        /** Winetricks dependency verbs to install into the game's prefix (e.g. `vcrun2022`, `corefonts`). */
        readonly deps?: unknown;
        /** Environment variables to set. */
        readonly env?: unknown;
        /** Direct-mode executable path launched via `rigg <game>`. */
        readonly exe?: unknown;
        /** Wrap the game with `gamemoderun`. */
        readonly gamemode?: unknown;
        /** Gamescope wrapper settings. */
        readonly gamescope?: unknown;
        /** Optional game title passed to `ludusavi` (defaults to the game key or built-in recipe name). */
        readonly ludusaviName?: unknown;
        /** Wrap the game with `mangohud`. */
        readonly mangohud?: unknown;
        /** Value for `MANGOHUD_CONFIG` when `mangohud` is enabled. */
        readonly mangohudConfig?: unknown;
        /** Case-insensitive substring matched against the executable basename. */
        readonly matchExe?: unknown;
        /** Shell commands executed after exit. */
        readonly postHooks?: unknown;
        /** Shell commands executed before launch. */
        readonly preHooks?: unknown;
        /** Explicit WINEPREFIX directory for `umu-run` / `winetricks`. */
        readonly prefix?: unknown;
        /** Named profiles enabled for this game. */
        readonly profiles?: unknown;
        /** Named runner from `runners`, `"native"`, or absolute path. */
        readonly runner?: unknown;
        /** Automatically run `ludusavi backup` after this game exits. */
        readonly saveBackup?: unknown;
        /** Prefix-relative savegame paths symlinked outside the prefix under `savesDir` (`[]` clears built-in/lower-layer saves). */
        readonly saves?: unknown;
        /** Steam AppID matched automatically when run as `rigg %command%`. */
        readonly steamAppId?: unknown;
        /** Wrap the game in `systemd-run --user --scope`. */
        readonly systemdScope?: unknown;
        /** GAMEID passed to `umu-run` for umu-protonfixes (e.g. `umu-1245620`). */
        readonly umuId?: unknown;
        /** Environment variables to unset before launch. */
        readonly unsetEnv?: unknown;
        /** Working directory for the game process. */
        readonly workingDir?: unknown;
      }>>;
      /** Symlink registered runners into ~/.local/share/Steam/compatibilitytools.d for Steam/Heroic/Lutris/Faugus. */
      readonly linkSteamCompatTools?: boolean;
      /** The rigg package used for build-time config validation and compat wrapping. */
      readonly package?: unknown;
      /** Named composable launch profiles. */
      readonly profiles?: Readonly<Record<string, {
        /** Winetricks dependency verbs to install into the game's prefix (e.g. `vcrun2022`, `corefonts`). */
        readonly deps?: unknown;
        /** Environment variables to set. */
        readonly env?: unknown;
        /** Wrap the game with `gamemoderun`. */
        readonly gamemode?: unknown;
        /** Gamescope wrapper settings. */
        readonly gamescope?: unknown;
        /** Wrap the game with `mangohud`. */
        readonly mangohud?: unknown;
        /** Value for `MANGOHUD_CONFIG` when `mangohud` is enabled. */
        readonly mangohudConfig?: unknown;
        /** Shell commands executed after exit. */
        readonly postHooks?: unknown;
        /** Shell commands executed before launch. */
        readonly preHooks?: unknown;
        /** Wrap the game in `systemd-run --user --scope`. */
        readonly systemdScope?: unknown;
        /** Environment variables to unset before launch. */
        readonly unsetEnv?: unknown;
      }>>;
      /** Registered Proton/Wine compatibility tool packages or paths. */
      readonly runners?: Readonly<Record<string, {
        /** Optional human-readable description. */
        readonly description?: unknown;
        /** Compatibility tool package (e.g. pkgs.proton-ge-bin). */
        readonly package?: unknown;
        /** Explicit filesystem path to a runner directory (alternative to `package`). */
        readonly path?: unknown;
      }>>;
      /** Base directory for external savegame symlinks, snapshots, and ludusavi backups (defaults to `$XDG_DATA_HOME/rigg/saves`). */
      readonly savesDir?: string | null;
    };
  };
  readonly rum?: {
    readonly desktops?: {
      readonly hyprland?: {
        /** Whether to enable Hyprland. */
        readonly enable?: boolean;
        /** Extra configuration that will be appended verbatim at the end of your `hyprland.conf`. */
        readonly extraConfig?: string;
        /** List of prefix of attributes to source at the top of the config. */
        readonly importantPrefixes?: readonly string[];
        /**
         * List of Hyprland plugins to use. Can either be packages or
         * absolute plugin paths.
         */
        readonly plugins?: readonly unknown[];
        /**
         * Hyprland configuration written in Nix. Entries with the same key
         * should be written as lists. Variables' and colors' names should be
         * quoted. See [Hyprland's documentation] for more examples.
         *
         * [Hyprland's documentation]: https://wiki.hyprland.org
         */
        readonly settings?: unknown | readonly unknown[] | null;
      };
      readonly niri?: {
        /**
         * [niri's wiki]: https://yalter.github.io/niri/Configuration%3A-Key-Bindings.html
         *
         * A list of key bindings that will be added to the configuration file. See [niri's wiki] for a complete list.
         */
        readonly binds?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
        /**
         * [niri's wiki]: https://yalter.github.io/niri/Configuration%3A-Introduction.html
         *
         * Lines of KDL code that are added to {file}`$XDG_CONFIG_HOME/niri/config.kdl`.
         * See a full list of options in [niri's wiki].
         * To add to environment, please see {option}`rum.desktops.niri.extraVariables`.
         *
         * Here's an example of adding a file to your niri configuration:
         *
         * ```nix
         *   config = builtins.readFile ./config.kdl;
         * ```
         *
         * Optionally, you can split your niri configuration into multiple KDL files like so:
         *
         * ```nix
         *   config = (lib.concatMapStringsSep "\n" builtins.readFile [./config.kdl ./binds.kdl]);
         * ```
         *
         * Finally, if you need to interpolate some Nix variables into your configuration:
         *
         * ```nix
         *   config = builtins.readFile ./config.kdl
         *     +
         *     # kdl
         *     ''
         *       focus-ring {
         *         active-color ${config.local.colors.border-active}
         *       }
         *     '';
         * ```
         */
        readonly config?: string;
        /** Whether to enable niri: A scrollable-tiling Wayland compositor. */
        readonly enable?: boolean;
        /**
         * [niri's wiki]: https://yalter.github.io/niri/Configuration%3A-Miscellaneous.html#environment
         *
         * Extra environmental variables to be added to Niri's `environment` node.
         * This can be used to override variables set in `environment.sessionVariables`.
         * You can therefore set a variable to `null` to force unset it in Niri. Learn more from [niri's wiki].
         */
        readonly extraVariables?: Readonly<Record<string, unknown>>;
        /**
         * [niri's wiki]: https://yalter.github.io/niri/Configuration%3A-Include.html
         *
         * A list of other files that will be included in the configuration file. See [niri's wiki] for more information.
         */
        readonly includes?: readonly unknown[];
        /**
         * The niri package to use. Only used to validate the generated config file. Set to `null` to
         * disable the check phase.
         */
        readonly package?: unknown;
        /**
         * [niri's wiki]: https://yalter.github.io/niri/Configuration%3A-Miscellaneous.html#spawn-at-startup
         *
         * A list of programs to be loaded with niri on startup. see [niri's wiki] for more details on the API.
         */
        readonly "spawn-at-startup"?: readonly readonly unknown[][];
      };
    };
    readonly environment?: {
      /** Whether to enable a warning for env vars not being implemented. */
      readonly hideWarning?: boolean;
    };
    readonly misc?: {
      readonly gtk?: {
        /**
         * Bookmarks used by GTK file managers (ex. Nautilus).
         * Each entry should have one of the following formats:
         * - `[uri]`
         * - `[uri] <display name>`
         */
        readonly bookmarks?: readonly string[];
        readonly css?: {
          /**
           * CSS to be written to {file}`$XDG_CONFIG_HOME/gtk-3.0/gtk.css`.
           * You can either use this as lines or you can reference
           * a CSS file from your theme's package (or both).
           */
          readonly gtk3?: string;
          /**
           * CSS to be written to {file}`$XDG_CONFIG_HOME/gtk-4.0/gtk.css`.
           * You can either use this as lines or you can reference
           * a CSS file from your theme's package (or both).
           */
          readonly gtk4?: string;
        };
        /** Whether to enable GTK configuration. */
        readonly enable?: boolean;
        /**
         * The location relative to {env}`$HOME` to write the GTK-2.0 settings to.
         * By default, apps search at {file}`$HOME/.gtkrc-2.0`, but the environmental
         * variable {env}`GTK2_RC_FILES` can be set to a different location.
         */
        readonly gtk2Location?: string;
        /**
         * The list of packages to be installed for gtk themes.
         * This list should consist of any packages that will be used
         * by your GTK theme(s).
         */
        readonly packages?: readonly unknown[];
        /**
         * The settings that will be written to the various gtk files
         * to configure the GTK theme. GTK documentation is perhaps
         * nebulous, but the [Arch Wiki entry] and the [official GTK
         * documentation] are decent places to start.
         *
         * Please note that each option name will have "gtk-" prepended
         * to it, so there is no need to include that on every single option.
         *
         * [Arch Wiki entry]: https://wiki.archlinux.org/title/GTK
         * [official GTK documentation]: https://docs.gtk.org/gtk3/class.Settings.html
         */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
    };
    readonly programs?: {
      readonly alacritty?: {
        /** Whether to enable Alacritty. */
        readonly enable?: boolean;
        /** The alacritty package to use. */
        readonly package?: unknown;
        /**
         * The configuration converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/alacritty/alacritty.toml`.
         * Please reference [Alacritty's documentation]
         * for config options.
         *
         * [Alacritty's documentation]: https://alacritty.org/config-alacritty.html
         */
        readonly settings?: unknown | readonly unknown[];
      };
      readonly beets?: {
        /** Whether to enable beets. */
        readonly enable?: boolean;
        /**
         * The beets package to use. To get plugins to work, you will need to override the beets derivation
         * with the plugins you want. Consult the [beets derivation] for a list of
         * available plugins.
         *
         * [beets derivation]: https://github.com/NixOS/nixpkgs/blob/master/pkgs/tools/audio/beets/builtin-plugins.nix
         */
        readonly package?: unknown;
        /**
         * Beets configuration that is written to {file}`$XDG_CONFIG_HOME/beets/config.yaml`.
         * Refer to the beets [documentation] for available options.
         *
         * If you would like to use plugins, please consult the description of
         * {option}`rum.programs.beets.package` and the
         * [official plugin documentation] on the plugins configuration.
         *
         * [documentation]: https://beets.readthedocs.io/en/stable/reference/config.html
         * [official plugin documentation]: https://beets.readthedocs.io/en/stable/reference/config.html#plugins
         */
        readonly settings?: unknown | readonly unknown[] | null;
      };
      readonly bottom?: {
        /** Whether to enable bottom. */
        readonly enable?: boolean;
        /** The bottom package to use. */
        readonly package?: unknown;
        /**
         * The configuration converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/bottom/bottom.toml`.
         *
         * Please reference [bottom's config file documentation]
         * for config options.
         *
         * [bottom's config file documentation]: https://bottom.pages.dev/stable/configuration/config-file
         */
        readonly settings?: unknown | readonly unknown[];
      };
      readonly chawan?: {
        /** Whether to enable chawan. */
        readonly enable?: boolean;
        /** The chawan package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/chawan/config.toml`.
         * Please reference [chawan's documentation] for config options.
         *
         * [chawan's documentation]: https://git.sr.ht/~bptato/chawan/tree/master/doc/config.md
         */
        readonly settings?: unknown | readonly unknown[];
      };
      readonly direnv?: {
        /**
         * Bash code loaded before every `.envrc`. Good for personal extensions.
         * Find community-maintained examples in [direnv's wiki]
         *
         * [direnv's wiki]: https://github.com/direnv/direnv/wiki
         */
        readonly direnvrc?: string;
        /** Whether to enable direnv. */
        readonly enable?: boolean;
        readonly integrations?: {
          readonly fish?: {
            /** Whether to enable direnv integration with fish. */
            readonly enable?: unknown;
          };
          readonly "nix-direnv"?: {
            /** Whether to enable direnv integration with nix-direnv. */
            readonly enable?: unknown;
            /** The nix-direnv package to use. */
            readonly package?: unknown;
          };
          readonly nushell?: {
            /** Whether to enable direnv integration with nushell. */
            readonly enable?: unknown;
          };
          readonly zsh?: {
            /** Whether to enable direnv integration with zsh. */
            readonly enable?: unknown;
          };
        };
        /** The direnv package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/direnv/direnv.toml`.
         * Please reference [direnv's documentation] for config options.
         *
         * [direnv's documentation]: https://direnv.net/man/direnv.toml.1.html
         */
        readonly settings?: unknown | readonly unknown[];
      };
      readonly dunst?: {
        /** Whether to enable dunst. */
        readonly enable?: boolean;
        /** The dunst package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/.config/dunst/dunstrc`.
         * Please reference [dunst's documentation] for config options.
         *
         * [dunst's documentation]: https://dunst-project.org/documentation
         */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly fastfetch?: {
        /** Whether to enable Fastfetch. */
        readonly enable?: boolean;
        /** The fastfetch package to use. */
        readonly package?: unknown;
        /**
         * The configuration written to {file}`$XDG_CONFIG_HOME/fastfetch/config.jsonc`.
         * Please reference [Json Schema] for more information.
         *
         * [Json Schema]: https://gitlab.com/CarterLi/fastfetch/-/wikis/Json-Schema
         */
        readonly settings?: unknown | readonly unknown[] | null;
      };
      readonly fish?: {
        /** A set of fish abbreviations, they will be set up with the `abbr --add` fish builtin. */
        readonly abbrs?: Readonly<Record<string, string>>;
        /** A set of fish aliases, they will be set up with the `alias` fish builtin. */
        readonly aliases?: Readonly<Record<string, string>>;
        /** The main configuration for fish, written verbatim to `.config/fish/config.fish`. */
        readonly config?: string;
        /**
         * Extra configuration files, they will all be written verbatim
         * to {file}`$XDG_CONFIG_HOME/fish/conf.d/<name>.fish`.
         *
         * Those files are run before {file}`$XDG_CONFIG_HOME/fish/config.fish` as per the [fish documentation].
         *
         * [fish documentation]: https://fishshell.com/docs/current/language.html#configuration-files
         */
        readonly earlyConfigFiles?: Readonly<Record<string, string>>;
        /** Whether to enable fish. */
        readonly enable?: boolean;
        /**
         * A fish function which is being written to `.config/fish/functions/<name>.fish`.
         *
         * If the input value is a string, its contents will be wrapped
         * inside of a function declaration, like so:
         * ```fish
         * function <name>;
         *     <function body>
         * end
         * ```
         * Otherwise you are expected to handle that yourself.
         */
        readonly functions?: Readonly<Record<string, unknown>>;
        /** The fish package to use. */
        readonly package?: unknown;
        /**
         * An attrset of plugins.
         *
         * In the case where a plugin is a 'vendored' plugin, all we are doing is adding that
         * plugin to `hjem.users.<name>.packages`. As fish automatically discovers those files.
         *
         * A vendored plugin is denoted by the existence of one of the following files in its derivation:
         * - /share/fish/vendor_conf.d
         * - /share/fish/vendor_completions.d
         * - /share/fish/vendor_functions.d
         *
         * This will be the case with plugins present in `pkgs.fishPlugins`.
         *
         * For the remaining cases, a file will be created at `~/.config/fish/conf.d/rum-plugin-<name>.fish`.
         * It will attempt to handle or source a variety of expected files from the derivation. Those files are:
         *
         * - `/functions`: is added to `fish_function_path`
         * - `/completions`: is added to `fish_complete_path`
         * - `/conf.d/*`, `/key_bindings.fish`, `/init.fish`: sourced in this order
         *
         * If a plugin seems to not work, verify that it contains one of the aformentioned files.
         */
        readonly plugins?: Readonly<Record<string, string>>;
      };
      readonly flameshot?: {
        /** Whether to enable flameshot. */
        readonly enable?: boolean;
        /** The flameshot package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/flameshot/flameshot.ini`.
         * Please reference [flameshot's example config] for config options.
         *
         * [flameshot's example config]: https://github.com/flameshot-org/flameshot/blob/master/flameshot.example.ini
         */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly foot?: {
        /** Whether to enable foot. */
        readonly enable?: boolean;
        /** The foot package to use. */
        readonly package?: unknown;
        /**
         * Settings are written as an INI file to {file}`$XDG_CONFIG_HOME/foot/foot.ini`.
         *
         * Refer to {manpage}`foot.ini(5)` or the [upstream template]
         * for all available options.
         *
         * [upstream template]: https://github.com/aome510/spotify-player/blob/master/docs/config.md#themes
         */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly fuzzel?: {
        /** Whether to enable fuzzel. */
        readonly enable?: boolean;
        /** The fuzzel package to use. */
        readonly package?: unknown;
        /**
         * Is written to {file}`$XDG_CONFIG_HOME/fuzzel/fuzzel.ini`.
         *
         * Please reference {manpage}`fuzzel.ini(5)` for configuration options.
         */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly fzf?: {
        /** Whether to enable fzf. */
        readonly enable?: boolean;
        readonly integrations?: {
          readonly fish?: {
            /** Whether to enable fzf integration with fish. */
            readonly enable?: unknown;
          };
          readonly zsh?: {
            /** Whether to enable fzf integration with zsh. */
            readonly enable?: unknown;
          };
        };
        /** The fzf package to use. */
        readonly package?: unknown;
      };
      readonly gammastep?: {
        /** Whether to enable gammastep. */
        readonly enable?: boolean;
        /**
         * Executable hooks written to {file}`$XDG_CONFIG_HOME/gammastep/hooks/*`.
         * Refer to {manpage}`gammastep(1)` for more information.
         *
         * Use any writer you like, such as {command}`pkgs.writeShellScript` or
         * {command}`pkgs.writers.writePython3`, to build the script.
         * If using a Nix path, make sure that gammastep can e[x]ecute the file.
         */
        readonly hooks?: Readonly<Record<string, string>>;
        readonly integrations?: {
          readonly systemd?: {
            /** Whether to enable gammastep integration with systemd. */
            readonly enable?: unknown;
          };
        };
        /** The gammastep package to use. */
        readonly package?: unknown;
        /**
         * Settings are written as an INI file to {file}`$XDG_CONFIG_HOME/gammastep/config.ini`.
         * Refer to {manpage}`gammastep(1)` for more information. Its [example configuration]
         * may also be useful.
         *
         * [example configuration]: https://gitlab.com/chinstrap/gammastep/-/blob/master/gammastep.conf.sample
         */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly ghostty?: {
        /** Whether to enable Ghostty. */
        readonly enable?: boolean;
        /** The ghostty package to use. You can use an override to configure some settings baked into the package. */
        readonly package?: unknown;
        /**
         * The configuration converted to INI and written to {file}`$XDG_CONFIG_HOME/ghostty/config`.
         * Please consult [Ghostty's option reference]
         * for configuration options.
         *
         * [Ghostty's option reference]: https://ghostty.org/docs/config/reference
         */
        readonly settings?: Readonly<Record<string, readonly unknown[]>>;
        /**
         * An attribute set of themes, with the key as the theme name.
         * Please reference [Ghostty's color theme documentation]
         * for configuration options.
         *
         * [Ghostty's color theme documentation]: https://ghostty.org/docs/features/theme
         */
        readonly themes?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly git?: {
        /**
         * Global user-level version of .gitattributes written to
         * {file}`$XDG_CONFIG_HOME/git/attributes`.
         */
        readonly attributes?: string;
        /** Whether to enable git. */
        readonly enable?: boolean;
        /**
         * Global user-level version of .gitignore written to
         * {file}`$XDG_CONFIG_HOME/git/ignore`.
         */
        readonly ignore?: string;
        readonly integrations?: {
          readonly difftastic?: {
            /** Whether to enable git integration with difftastic. */
            readonly enable?: unknown;
            /**
             * Command-line flags passed to `difft`. Please run `difft --help` for
             * configuration options.
             */
            readonly flags?: unknown;
            /** The difftastic package to use. */
            readonly package?: unknown;
          };
        };
        /** The git package to use. */
        readonly package?: unknown;
        /** Settings that will be written to your configuration file. */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly helix?: {
        /** Whether to enable Helix. */
        readonly enable?: boolean;
        /**
         * The languages configurations converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/helix/languages.toml`. Please reference
         * [Helix's language documentation] for config options.
         *
         * [Helix's language documentation]: https://docs.helix-editor.com/languages.html
         */
        readonly languages?: unknown | readonly unknown[];
        /** The helix package to use. */
        readonly package?: unknown;
        /**
         * The editor configuration converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/helix/config.toml`. Please reference
         * [Helix's documentation] for config options.
         *
         * [Helix's documentation]: https://docs.helix-editor.com/editor.html
         */
        readonly settings?: unknown | readonly unknown[];
        /**
         * The custom themes converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/helix/themes/`. Please reference
         * [Helix's theming documentation] for config options.
         *
         * [Helix's theming documentation]: https://docs.helix-editor.com/themes.html
         */
        readonly themes?: Readonly<Record<string, unknown>>;
      };
      readonly hypridle?: {
        /** Whether to enable hypridle. */
        readonly enable?: boolean;
        /** The hypridle package to use. */
        readonly package?: unknown;
        /**
         * Is written to {file}`$XDG_CONFIG_HOME/hypr/hypridle.conf`.
         *
         * Configuration options can be found on the [Hyprland Wiki].
         *
         * [Hyprland Wiki]: https://wiki.hyprland.org/Hypr-Ecosystem/hypridle
         */
        readonly settings?: unknown | readonly unknown[] | null;
      };
      readonly hyprlock?: {
        /** Whether to enable hyprlock. */
        readonly enable?: boolean;
        /** The hyprlock package to use. */
        readonly package?: unknown;
        /**
         * Is written to {file}`$XDG_CONFIG_HOME/hypr/hyprlock.conf`.
         *
         * Configuration options can be found on the [Hyprland Wiki].
         *
         * [Hyprland Wiki]: https://wiki.hyprland.org/Hypr-Ecosystem/hyprlock
         */
        readonly settings?: unknown | readonly unknown[] | null;
      };
      readonly imv?: {
        /** Whether to enable imv. */
        readonly enable?: boolean;
        /** The imv package to use. */
        readonly package?: unknown;
        /**
         * Settings are written as an INI file to {file}`$XDG_CONFIG_HOME/imv/config`.
         * The lists are separated between options, aliases, and binds.
         * Please reference {manpage}`IMV(5)` to configure it accordingly.
         */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly keepassxc?: {
        /** Whether to enable KeePassXC. */
        readonly enable?: boolean;
        /** The keepassxc package to use. */
        readonly package?: unknown;
        /**
         * Settings are written as an INI file to {file}`$XDG_CONFIG_HOME/keepassxc/keepassxc.ini`. Please reference
         * [KeePassXC's User Guide].
         *
         * It also can be configured by toggling options through the GUI, but this does not seem documented.
         *
         * [KeePassXC's User Guide]: https://keepassxc.org/docs/KeePassXC_UserGuide
         */
        readonly settings?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
      readonly kitty?: {
        /** Whether to enable kitty. */
        readonly enable?: boolean;
        readonly integrations?: {
          readonly fish?: {
            /** Whether to enable kitty integration with fish. */
            readonly enable?: unknown;
          };
          readonly zsh?: {
            /** Whether to enable kitty integration with zsh. */
            readonly enable?: unknown;
          };
        };
        /** The kitty package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/kitty/kitty.conf`.
         * Please reference [kitty's documentation] for config options.
         *
         * [kitty's documentation]: https://sw.kovidgoyal.net/kitty/conf/
         */
        readonly settings?: Readonly<Record<string, readonly unknown[]>>;
        readonly theme?: {
          /**
           * Dark theme to be linked to {file}`$XDG_CONFIG_HOME/kitty/dark-theme.auto.conf`.
           * This theme is set when your OS theme is set to dark.
           *
           * Please reference [kitty-themes' repository] for available themes.
           *
           * [kitty-themes' repository]: https://github.com/kovidgoyal/kitty-themes
           */
          readonly dark?: string | null;
          /**
           * Light theme to be linked to {file}`$XDG_CONFIG_HOME/kitty/light-theme.auto.conf`.
           * This theme is set when your OS theme is set to light.
           *
           * Please reference [kitty-themes' repository] for available themes.
           *
           * [kitty-themes' repository]: https://github.com/kovidgoyal/kitty-themes
           */
          readonly light?: string | null;
          /**
           * no-preference theme to be linked to {file}`$XDG_CONFIG_HOME/kitty/no-preference-theme.auto.conf`.
           * This theme is set when your OS does not specify any theme preference.
           *
           * Please reference [kitty-themes' repository] for available themes.
           *
           * [kitty-themes' repository]: https://github.com/kovidgoyal/kitty-themes
           */
          readonly "no-preference"?: string | null;
        };
      };
      readonly lsd?: {
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/lsd/colors.yaml`, defining the colors used by lsd.
         * Please reference [lsd's color theme example] to configure it accordingly.
         *
         * [lsd's color theme example]: https://github.com/lsd-rs/lsd#color-theme-file-content
         */
        readonly colors?: unknown | readonly unknown[] | null;
        /** Whether to enable LSD (LSDeluxe). */
        readonly enable?: boolean;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/lsd/icons.yaml`, defining the icons used by lsd.
         * Please reference [lsd's icon theme example] to configure it accordingly.
         *
         * [lsd's icon theme example]: https://github.com/lsd-rs/lsd#icon-theme
         */
        readonly icons?: unknown | readonly unknown[] | null;
        /** The lsd package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/lsd/config.yaml`, defining lsd settings.
         * Please reference  [lsd's example configuration] to configure it accordingly.
         *
         * [lsd's example configuration]: https://github.com/lsd-rs/lsd#config-file-content
         */
        readonly settings?: unknown | readonly unknown[] | null;
      };
      readonly mpv?: {
        /**
         * Inputs converted and written to
         * {file}`$XDG_CONFIG_HOME/mpv/input.conf`.
         *
         * See the manpage {manpage}`mpv(1)`
         * for more information.
         */
        readonly bindings?: Readonly<Record<string, string>>;
        /**
         * Configuration converted and written to
         * {file}`$XDG_CONFIG_HOME/mpv/mpv.conf`.
         *
         * See the manpage {manpage}`mpv(1)`
         * for the full list of options.
         */
        readonly config?: Readonly<Record<string, unknown>>;
        /** Whether to enable mpv. */
        readonly enable?: boolean;
        /** The mpv package to use. */
        readonly package?: unknown;
        /**
         * Profiles converted and written to
         * {file}`$XDG_CONFIG_HOME/mpv/mpv.conf`.
         *
         * See the manpage {manpage}`mpv(1)`
         * for more information.
         */
        readonly profiles?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
        /**
         * Script options converted and written to
         * {file}`$XDG_CONFIG_HOME/mpv/script-opts/<name>.conf`.
         *
         * See the manpage {manpage}`mpv(1)`
         * for the full list of options of builtin scripts.
         */
        readonly scriptOpts?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
        /** List of scripts to use with mpv. */
        readonly scripts?: readonly unknown[];
      };
      readonly ncmpcpp?: {
        /**
         * Custom bindings configuration written to {file}`$XDG_CONFIG_HOME/ncmpcpp/bindings`.
         * Please reference {manpage}`ncmpcpp(1)` to configure it accordingly, or consult
         * [ncmpcpp's example bindings file].
         *
         * The lists are separated between keys, for actions ran on keypresses, and commands, for actions ran
         * on commands. The option's example demonstrates this greatly.
         *
         * [ncmpcpp's example bindings file]: https://github.com/ncmpcpp/ncmpcpp/blob/master/doc/bindings
         */
        readonly bindings?: Readonly<Record<string, readonly unknown[]>>;
        /** Whether to enable ncmpcpp, a mpd-based music player.. */
        readonly enable?: boolean;
        /** The ncmpcpp package to use. You can override the package to customize certain settings that are baked into the package. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/ncmpcpp/config`.
         * Please reference {manpage}`ncmpcpp(1)` to configure it accordingly, or consult [ncmpcpp's example configuration].
         *
         * [ncmpcpp's example configuration]: https://github.com/ncmpcpp/ncmpcpp/blob/master/doc/config
         */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      readonly neovide?: {
        /** Whether to enable neovide. */
        readonly enable?: boolean;
        /** The neovide package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/neovide/config.toml`.
         * Please reference [neovide's documentation] for config options.
         *
         * [neovide's documentation]: https://neovide.dev/config-file.html
         */
        readonly settings?: unknown | readonly unknown[];
      };
      readonly "nix-your-shell"?: {
        /** Whether to enable nix-your-shell. */
        readonly enable?: boolean;
        readonly integrations?: {
          readonly fish?: {
            /** Whether to enable nix-your-shell integration with fish. */
            readonly enable?: unknown;
          };
          readonly nushell?: {
            /** Whether to enable nix-your-shell integration with nushell. */
            readonly enable?: unknown;
          };
          readonly zsh?: {
            /** Whether to enable nix-your-shell integration with zsh. */
            readonly enable?: unknown;
          };
        };
        /** The nix-your-shell package to use. */
        readonly package?: unknown;
      };
      readonly nushell?: {
        /**
         * A set of aliases for nushell, converted into nu and written to
         * {file}`$XDG_CONFIG_HOME/nushell/config.nu`. Please note that we cannot
         * handle complex aliases that use `def` at this time.
         *
         * Please see [The Nushell Book] for a simple tutorial.
         *
         * [The Nushell Book]: https://www.nushell.sh/book/aliases.html
         */
        readonly aliases?: Readonly<Record<string, unknown>>;
        /** Whether to enable nushell. */
        readonly enable?: boolean;
        /**
         * [The Nushell Book]: https://www.nushell.sh/book/configuration.html
         *
         * Extra configuration to be written to {file}`$XDG_CONFIG_HOME/nushell/env.nu`.
         * Please keep in mind that the upstream documentation generally advises against
         * writing to this file, and instead suggests using {file}`$XDG_CONFIG_HOME/nushell/config.nu`.
         *
         * See [The Nushell Book] for more info.
         */
        readonly envFile?: string;
        /**
         * Extra configuration to be written to {file}`$XDG_CONFIG_HOME/nushell/config.nu`.
         *
         * Please see [The Nushell Book] for more info.
         *
         * [The Nushell Book]: https://www.nushell.sh/book/configuration.html
         */
        readonly extraConfig?: string;
        /**
         * Nushell may be used as a login shell, so this option writes to
         * {file}`$XDG_CONFIG_HOME/nushell/login.nu` to allow you to configure
         * nushell as your login shell.
         *
         * Please recognize that this is mainly for advanced users and is not
         * for the faint of heart. Direct your questions and concerns to
         * [The Nushell Book] for more information.
         *
         * [The Nushell Book]: https://www.nushell.sh/book/configuration.html#configuring-nu-as-a-login-shell
         */
        readonly loginFile?: string;
        /** The nushell package to use. */
        readonly package?: unknown;
        /**
         * A list of plugin packages to be installed and added to the
         * nushell plugin registry.
         */
        readonly plugins?: readonly unknown[];
        /**
         * A set of options for nushell, flattened, prepended with `$env.config` to avoid overwriting
         * (tables of config are overwritten if they occupy the same namespace). It is then written
         * to {file}`$XDG_CONFIG_HOME/nushell/config.nu`.
         *
         * Please see [The Nushell Book] for configuration options.
         *
         * [The Nushell Book]: https://www.nushell.sh/book/configuration.html
         */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      readonly "obs-studio"?: {
        /** Whether to enable OBS Studio. */
        readonly enable?: boolean;
        /** The obs-studio package to use. You can override the package to install plugins. */
        readonly package?: unknown;
      };
      readonly "spotify-player"?: {
        /** Whether to enable spotify_player. */
        readonly enable?: boolean;
        /**
         * Sets of keymaps and actions converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/spotify-player/keymap.toml`.
         * See example for how to format declarations.
         *
         * Please reference [spotify_player's keymaps documentation]
         * for more information.
         *
         * [spotify_player's keymaps documentation]: https://github.com/aome510/spotify-player/blob/master/docs/config.md#keymaps
         */
        readonly keymap?: unknown | readonly unknown[];
        /**
         * The spotify-player package to use. You can use an override to configure certain settings
         * baked into the package.
         */
        readonly package?: unknown;
        /**
         * The configuration converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/spotify-player/app.toml`.
         *
         * Please reference [spotify_player's configuration documentation]
         * for configuration options.
         *
         * [spotify_player's configuration documentation]: https://github.com/aome510/spotify-player/blob/master/docs/config.md#general
         */
        readonly settings?: unknown | readonly unknown[];
        /**
         * The theme converted into TOML and written to
         * {file}`$XDG_CONFIG_HOME/spotify-player/themes.toml`.
         *
         * Please reference [spotify_player's theme documentation]
         * for configuration options.
         *
         * [spotify_player's theme documentation]: https://github.com/aome510/spotify-player/blob/master/docs/config.md#themes
         */
        readonly themes?: readonly unknown[];
      };
      readonly starship?: {
        /** Whether to enable starship module.. */
        readonly enable?: boolean;
        readonly integrations?: {
          readonly fish?: {
            /** Whether to enable starship integration with fish. */
            readonly enable?: unknown;
          };
          readonly nushell?: {
            /** Whether to enable starship integration with nushell. */
            readonly enable?: unknown;
          };
          readonly zsh?: {
            /** Whether to enable starship integration with zsh. */
            readonly enable?: unknown;
          };
        };
        /** The starship package to use. */
        readonly package?: unknown;
        /**
         * The configuration converted to TOML and written to {file}`$XDG_CONFIG_HOME/starship.toml`.
         * Please reference [Starship's documentation] for configuration options.
         *
         * [Starship's documentation]: https://starship.rs/config
         */
        readonly settings?: unknown | readonly unknown[];
        readonly transience?: {
          /** Whether to enable enable transience. */
          readonly enable?: boolean;
        };
      };
      readonly tealdeer?: {
        /** Whether to enable tealdeer. */
        readonly enable?: boolean;
        /** The tealdeer package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/tealdeer/config.toml`.
         * Please reference [tealdeer's documentation] for config options.
         *
         * [tealdeer's documentation]: https://tealdeer-rs.github.io/tealdeer/config.html
         */
        readonly settings?: unknown | readonly unknown[];
      };
      readonly tofi?: {
        /** Whether to enable tofi. */
        readonly enable?: boolean;
        /** The tofi package to use. */
        readonly package?: unknown;
        /**
         * The configuration converted into "key = value" and written to
         * {file}`$XDG_CONFIG_HOME/tofi/config`. Please reference
         * {manpage}`tofi(5)`, or see an example at
         * [tofi's default configuration].
         *
         * [tofi's default configuration]: https://github.com/philj56/tofi/blob/master/doc/config
         */
        readonly settings?: Readonly<Record<string, unknown>>;
      };
      readonly vscode?: {
        /** Whether to enable Visual Studio Code. */
        readonly enable?: boolean;
        /** The vscode package to use. */
        readonly package?: unknown;
        /**
         * The configuration converted into JSON and written to
         * {file}`$XDG_CONFIG_HOME/Code/User/settings.json`.
         *
         * Please reference [Visual Studio Code's official documentation]
         * for more information.
         *
         * [Visual Studio Code's official documentation]: https://code.visualstudio.com/docs/getstarted/settings#_settings-json-file
         */
        readonly settings?: unknown | readonly unknown[] | null;
      };
      readonly yazi?: {
        /** Whether to enable yazi file manager. */
        readonly enable?: boolean;
        /**
         * The keymap configurations converted to TOML and written to {file}`$XDG_CONFIG_HOME/yazi/keymap.toml`.
         * Please reference [yazi's keymap configuration documentation] for configuration options.
         *
         * [yazi's keymap configuration documentation]: https://yazi-rs.github.io/docs/configuration/keymap
         */
        readonly keymap?: unknown | readonly unknown[];
        /** The yazi package to use. */
        readonly package?: unknown;
        /**
         * The configurations converted to TOML and written to {file}`$XDG_CONFIG_HOME/yazi/yazi.toml`.
         * Please reference [yazi's configuration documentation] for configuration options.
         *
         * [yazi's configuration documentation]: https://yazi-rs.github.io/docs/configuration/yazi
         */
        readonly settings?: unknown | readonly unknown[];
        /**
         * The keymap configurations converted to TOML and written to {file}`$XDG_CONFIG_HOME/yazi/theme.toml`.
         * Please reference [yazi's theming configuration documentation] for configuration options.
         *
         * [yazi's theming configuration documentation]: https://yazi-rs.github.io/docs/configuration/theme
         */
        readonly theme?: unknown | readonly unknown[];
      };
      readonly zed?: {
        /** Whether to enable zed. */
        readonly enable?: boolean;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/zed/keymap.json`.
         * Please reference [zed's documentation] for config options.
         *
         * [zed's documentation]: https://zed.dev/docs/key-bindings
         */
        readonly keymap?: unknown | readonly unknown[] | null;
        /** The zed-editor package to use. */
        readonly package?: unknown;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/zed/settings.json`.
         * Please reference [zed's documentation] for config options.
         *
         * [zed's documentation]: https://zed.dev/docs/configuring-zed
         */
        readonly settings?: unknown | readonly unknown[] | null;
        /**
         * Custom scoped snippets written to {file}`$XDG_CONFIG_HOME/zed/snippets/*.json`
         * Please reference [zed's documentation] for more details.
         *
         * [zed's documentation]: https://zed.dev/docs/snippets
         */
        readonly snippets?: Readonly<Record<string, unknown>>;
        /**
         * Configuration written to {file}`$XDG_CONFIG_HOME/zed/tasks.json`.
         * Please reference [zed's documentation] for config options.
         *
         * [zed's documentation]: https://zed.dev/docs/tasks
         */
        readonly tasks?: unknown | readonly unknown[] | null;
        /**
         * Custom themes written to {file}`$XDG_CONFIG_HOME/zed/themes/*.json`
         * Please reference [zed's documentation] for more details.
         *
         * [zed's documentation]: https://zed.dev/docs/extensions/themes
         */
        readonly themes?: Readonly<Record<string, unknown>>;
      };
      readonly zoxide?: {
        /** Whether to enable zoxide. */
        readonly enable?: boolean;
        /**
         * Command-line flags passed to `zoxide init`.
         * Please reference [zoxide's documentation] for configuration options.
         *
         * [zoxide's documentation]: https://github.com/ajeetdsouza/zoxide#flags
         */
        readonly flags?: readonly string[];
        readonly integrations?: {
          readonly fish?: {
            /** Whether to enable zoxide integration with fish. */
            readonly enable?: unknown;
          };
          readonly nushell?: {
            /** Whether to enable zoxide integration with nushell. */
            readonly enable?: unknown;
          };
          readonly zsh?: {
            /** Whether to enable zoxide integration with zsh. */
            readonly enable?: unknown;
          };
        };
        /** The zoxide package to use. */
        readonly package?: unknown;
      };
      readonly zsh?: {
        /** Whether to enable zsh. */
        readonly enable?: boolean;
        /**
         * Commands that will be added verbatim to {file}`.zshrc`.
         *
         * A good starting point for learning how to configure zsh is the [Arch Wiki entry].
         *
         * [Arch Wiki entry]: https://wiki.archlinux.org/title/Zsh
         */
        readonly initConfig?: string;
        /**
         * Commands that will be added verbatim to {file}`.zlogin`.
         *
         * A good starting point for learning how to configure zsh is the [Arch Wiki entry].
         *
         * [Arch Wiki entry]: https://wiki.archlinux.org/title/Zsh
         */
        readonly loginConfig?: string;
        /**
         * Commands that will be added verbatim to {file}`.zlogout`.
         *
         * A good starting point for learning how to configure zsh is the [Arch Wiki entry].
         *
         * [Arch Wiki entry]: https://wiki.archlinux.org/title/Zsh
         */
        readonly logoutConfig?: string;
        /** The zsh package to use. */
        readonly package?: unknown;
        /**
         * An attrset of plugins to load into zsh. Configuration of the former can be done and is advised to be
         * done at this level, for the sake of organization.
         */
        readonly plugins?: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
      };
    };
  };
  readonly splice?: {
    /** Template files to splice into `files.<name>.text` (`$HOME`-relative). */
    readonly files?: Readonly<Record<string, {
      /** Override `config.splice.keepMarkers` for this entry. */
      readonly keepMarkers?: boolean | null;
      /** Override `config.splice.prefix` for this entry. */
      readonly prefix?: string | null;
      /** Template file path to splice. */
      readonly source: string;
      /** Override `config.splice.strict` for this entry. */
      readonly strict?: boolean | null;
      /** Extra variables merged over `config.splice.vars` for this entry. */
      readonly vars?: Readonly<Record<string, unknown>>;
    }>>;
    /** Preserve comment markers in the rendered output. */
    readonly keepMarkers?: boolean;
    /** Marker namespace used in comments and inline tokens (e.g. `@splice:foo` or `@nixos:foo`). */
    readonly prefix?: string;
    /** Render a string using `config.splice` settings and `vars`. */
    readonly render: unknown;
    /** Recursively render all files in a directory into a `{ relPath = text; }` attrset. */
    readonly renderDir: unknown;
    /** Recursively render all files in a directory with extra variables merged over `config.splice.vars`. */
    readonly renderDirWith: unknown;
    /** Read and render a file path using `config.splice` settings and `vars`. */
    readonly renderFile: unknown;
    /** Read and render a file path with extra variables merged over `config.splice.vars`. */
    readonly renderFileWith: unknown;
    /** Render a string with extra variables merged over `config.splice.vars`. */
    readonly renderWith: unknown;
    /** Fail evaluation when a non-optional slot or inline token has no matching variable. */
    readonly strict?: boolean;
    /** Variables and replacement snippets exposed to spliced config files (nested attrsets addressed via dot paths). */
    readonly vars?: Readonly<Record<string, unknown>>;
    /** Template directories to recursively splice into `xdg.config.files`. Keys are target prefixes under `$XDG_CONFIG_HOME` (use `""` for root). */
    readonly xdgConfigDirs?: Readonly<Record<string, {
      /** Predicate on relative paths to include when splicing the directory. */
      readonly filter?: unknown;
      /** Override `config.splice.keepMarkers` for this entry. */
      readonly keepMarkers?: boolean | null;
      /** Override `config.splice.prefix` for this entry. */
      readonly prefix?: string | null;
      /** Template directory path to recursively splice. */
      readonly source: string;
      /** Override `config.splice.strict` for this entry. */
      readonly strict?: boolean | null;
      /** Extra variables merged over `config.splice.vars` for this entry. */
      readonly vars?: Readonly<Record<string, unknown>>;
    }>>;
    /** Template files to splice into `xdg.config.files.<name>.text`. Accepts a path or `{ source, vars, prefix, strict, keepMarkers }`. */
    readonly xdgConfigFiles?: Readonly<Record<string, {
      /** Override `config.splice.keepMarkers` for this entry. */
      readonly keepMarkers?: boolean | null;
      /** Override `config.splice.prefix` for this entry. */
      readonly prefix?: string | null;
      /** Template file path to splice. */
      readonly source: string;
      /** Override `config.splice.strict` for this entry. */
      readonly strict?: boolean | null;
      /** Extra variables merged over `config.splice.vars` for this entry. */
      readonly vars?: Readonly<Record<string, unknown>>;
    }>>;
  };
  /** The owner of a given home directory. */
  readonly user: string;
  readonly xdg?: {
    readonly cache?: {
      /**
       * The XDG cache directory for the user, to which files configured in
       * {option}`hjem.users.<username>.xdg.cache.files` will be relative to by default.
       *
       * Adds {env}`XDG_CACHE_HOME` to {option}`environment.sessionVariables` for
       * this user if changed.
       */
      readonly directory?: string;
      /** Hjem-managed cache files. */
      readonly files?: Readonly<Record<string, {
        /**
         * Whether to "clobber" existing target paths.
         *
         * - If using the **systemd-tmpfiles** hook (Linux only), tmpfile rules
         *   will be constructed with `L+` (*re*create) instead of `L`
         *   (create) type while this is set to `true`.
         */
        readonly clobber?: unknown;
        /** Whether to enable creation of this file. */
        readonly enable?: unknown;
        /** Whether to set the execute bit on the target file. */
        readonly executable?: unknown;
        /**
         * Function that when applied to `value` will create the `source` or `text` of the file.
         *
         * Detection is automatic, as we check if the `generator` generates a derivation or a string after applying to `value`.
         */
        readonly generator?: unknown;
        /** Group ID to set as owner on the target path. */
        readonly gid?: unknown;
        /** Permissions (in octal) to set on the target path. */
        readonly permissions?: unknown;
        /** Path of the source file or directory. */
        readonly source?: unknown;
        /** Path to target file relative to `/home/user/.cache`. */
        readonly target: unknown;
        /** Text of the file. */
        readonly text?: unknown;
        /** Type of path to create. */
        readonly type?: unknown;
        /** User ID to set as owner on the target path. */
        readonly uid?: unknown;
        /** Value passed to the `generator`. */
        readonly value?: unknown;
      }>>;
    };
    readonly config?: {
      /**
       * The XDG config directory for the user, to which files configured in
       * {option}`hjem.users.<username>.xdg.config.files` will be relative to by default.
       *
       * Adds {env}`XDG_CONFIG_HOME` to {option}`environment.sessionVariables` for
       * this user if changed.
       */
      readonly directory?: string;
      /** Hjem-managed config files. */
      readonly files?: Readonly<Record<string, {
        /**
         * Whether to "clobber" existing target paths.
         *
         * - If using the **systemd-tmpfiles** hook (Linux only), tmpfile rules
         *   will be constructed with `L+` (*re*create) instead of `L`
         *   (create) type while this is set to `true`.
         */
        readonly clobber?: unknown;
        /** Whether to enable creation of this file. */
        readonly enable?: unknown;
        /** Whether to set the execute bit on the target file. */
        readonly executable?: unknown;
        /**
         * Function that when applied to `value` will create the `source` or `text` of the file.
         *
         * Detection is automatic, as we check if the `generator` generates a derivation or a string after applying to `value`.
         */
        readonly generator?: unknown;
        /** Group ID to set as owner on the target path. */
        readonly gid?: unknown;
        /** Permissions (in octal) to set on the target path. */
        readonly permissions?: unknown;
        /** Path of the source file or directory. */
        readonly source?: unknown;
        /** Path to target file relative to `/home/user/.config`. */
        readonly target: unknown;
        /** Text of the file. */
        readonly text?: unknown;
        /** Type of path to create. */
        readonly type?: unknown;
        /** User ID to set as owner on the target path. */
        readonly uid?: unknown;
        /** Value passed to the `generator`. */
        readonly value?: unknown;
      }>>;
    };
    readonly data?: {
      /**
       * The XDG data directory for the user, to which files configured in
       * {option}`hjem.users.<username>.xdg.data.files` will be relative to by default.
       *
       * Adds {env}`XDG_DATA_HOME` to {option}`environment.sessionVariables` for
       * this user if changed.
       */
      readonly directory?: string;
      /** Hjem-managed data files. */
      readonly files?: Readonly<Record<string, {
        /**
         * Whether to "clobber" existing target paths.
         *
         * - If using the **systemd-tmpfiles** hook (Linux only), tmpfile rules
         *   will be constructed with `L+` (*re*create) instead of `L`
         *   (create) type while this is set to `true`.
         */
        readonly clobber?: unknown;
        /** Whether to enable creation of this file. */
        readonly enable?: unknown;
        /** Whether to set the execute bit on the target file. */
        readonly executable?: unknown;
        /**
         * Function that when applied to `value` will create the `source` or `text` of the file.
         *
         * Detection is automatic, as we check if the `generator` generates a derivation or a string after applying to `value`.
         */
        readonly generator?: unknown;
        /** Group ID to set as owner on the target path. */
        readonly gid?: unknown;
        /** Permissions (in octal) to set on the target path. */
        readonly permissions?: unknown;
        /** Path of the source file or directory. */
        readonly source?: unknown;
        /** Path to target file relative to `/home/user/.local/share`. */
        readonly target: unknown;
        /** Text of the file. */
        readonly text?: unknown;
        /** Type of path to create. */
        readonly type?: unknown;
        /** User ID to set as owner on the target path. */
        readonly uid?: unknown;
        /** Value passed to the `generator`. */
        readonly value?: unknown;
      }>>;
    };
    readonly "mime-apps"?: {
      /**
       * Defines additional [associations] of applications with mimetypes, as
       * if the `.desktop` file was listing this mimetype in the first place.
       *
       * [associations]: https://specifications.freedesktop.org/mime-apps/latest/associations.html
       */
      readonly "added-associations"?: Readonly<Record<string, readonly string[]>>;
      /**
       * Indicates the [default application] to be used for a given mimetype.
       *
       * [default application]: https://specifications.freedesktop.org/mime-apps/latest/default.html
       */
      readonly "default-applications"?: Readonly<Record<string, readonly string[]>>;
      /**
       * Removes [associations] of applications with mimetypes, as if the
       * `.desktop` file was NOT listing this mimetype in the first place.
       *
       * [associations]: https://specifications.freedesktop.org/mime-apps/latest/associations.html
       */
      readonly "removed-associations"?: Readonly<Record<string, readonly string[]>>;
    };
    readonly state?: {
      /**
       * The XDG state directory for the user, to which files configured in
       * {option}`hjem.users.<username>.xdg.state.files` will be relative to by default.
       *
       * Adds {env}`XDG_STATE_HOME` to {option}`environment.sessionVariables` for
       * this user if changed.
       */
      readonly directory?: string;
      /** Hjem-managed state files. */
      readonly files?: Readonly<Record<string, {
        /**
         * Whether to "clobber" existing target paths.
         *
         * - If using the **systemd-tmpfiles** hook (Linux only), tmpfile rules
         *   will be constructed with `L+` (*re*create) instead of `L`
         *   (create) type while this is set to `true`.
         */
        readonly clobber?: unknown;
        /** Whether to enable creation of this file. */
        readonly enable?: unknown;
        /** Whether to set the execute bit on the target file. */
        readonly executable?: unknown;
        /**
         * Function that when applied to `value` will create the `source` or `text` of the file.
         *
         * Detection is automatic, as we check if the `generator` generates a derivation or a string after applying to `value`.
         */
        readonly generator?: unknown;
        /** Group ID to set as owner on the target path. */
        readonly gid?: unknown;
        /** Permissions (in octal) to set on the target path. */
        readonly permissions?: unknown;
        /** Path of the source file or directory. */
        readonly source?: unknown;
        /** Path to target file relative to `/home/user/.local/state`. */
        readonly target: unknown;
        /** Text of the file. */
        readonly text?: unknown;
        /** Type of path to create. */
        readonly type?: unknown;
        /** User ID to set as owner on the target path. */
        readonly uid?: unknown;
        /** Value passed to the `generator`. */
        readonly value?: unknown;
      }>>;
    };
  };
};
