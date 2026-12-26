export interface AlacrittyAppConfig {
  readonly general: {
    readonly live_config_reload: boolean;
  };
  readonly window: {
    readonly dimensions: { readonly columns: number; readonly lines: number };
    readonly padding: { readonly x: number; readonly y: number };
    readonly dynamic_padding: boolean;
    readonly decorations: "Full" | "None" | "Transparent" | "Buttonless";
    readonly opacity: number;
    readonly blur: boolean;
    readonly class: { readonly instance: string; readonly general: string };
  };
  readonly scrolling: {
    readonly history: number;
    readonly multiplier: number;
  };
  readonly font: {
    readonly normal: { readonly style: string };
    readonly bold: { readonly style: string };
    readonly italic: { readonly style: string };
    readonly bold_italic: { readonly style: string };
  };
  readonly selection: {
    readonly semantic_escape_chars: string;
    readonly save_to_clipboard: boolean;
  };
  readonly cursor: {
    readonly style: {
      readonly shape: "Block" | "Underline" | "Beam";
      readonly blinking: "Never" | "Off" | "On" | "Always";
    };
    readonly unfocused_hollow: boolean;
  };
  readonly mouse: {
    readonly hide_when_typing: boolean;
    readonly bindings: readonly {
      readonly mouse: string;
      readonly mods: string;
      readonly action: string;
    }[];
  };
}

export interface FootAppConfig {
  readonly main: { readonly pad: string };
  readonly scrollback: { readonly lines: number };
  readonly cursor: {
    readonly style: "block" | "beam" | "underline";
    readonly blink: "yes" | "no";
  };
  readonly mouse: {
    readonly "hide-when-typing": "yes" | "no";
  };
}

export interface GhosttyAppConfig {
  readonly keybind: readonly string[];
  readonly "background-blur": boolean;
  readonly "window-height": number;
  readonly "window-width": number;
}

export interface KittyAppConfig {
  readonly strip_trailing_spaces: "never" | "smart" | "always";
  readonly scrollback_lines: number;
  readonly tab_bar_style: "fade" | "slant" | "separator" | "powerline" | "custom" | "hidden";
  readonly tab_bar_edge: "top" | "bottom";
  readonly cursor_shape: "block" | "beam" | "underline";
  readonly shell_integration: string;
  readonly cursor_trail: number;
  readonly cursor_trail_decay: string;
  readonly cursor_trail_start_threshold: number;
}
