export type KeyCombo = string | readonly string[];

export interface KeybindExec {
  readonly key: KeyCombo;
  readonly cmd: readonly string[];
  readonly desc?: string;
  readonly locked?: boolean;
  readonly repeat?: boolean;
}

export interface KeymapsConfig {
  readonly editor: {
    readonly paragraphUp: KeyCombo;
    readonly paragraphDown: KeyCombo;
    readonly hover: KeyCombo;
    readonly toggleSidebar: KeyCombo;
  };
  readonly terminal: {
    readonly copy: KeyCombo;
    readonly paste: KeyCombo;
    readonly splitRight: KeyCombo;
    readonly splitDown: KeyCombo;
    readonly paneClose: KeyCombo;
    readonly paneZoom: KeyCombo;
    readonly focusLeft: KeyCombo;
    readonly focusDown: KeyCombo;
    readonly focusUp: KeyCombo;
    readonly focusRight: KeyCombo;
    readonly tabNew: KeyCombo;
    readonly tabClose: KeyCombo;
    readonly tabNext: KeyCombo;
    readonly tabPrev: KeyCombo;
    readonly zoomIn: KeyCombo;
    readonly zoomOut: KeyCombo;
    readonly zoomReset: KeyCombo;
  };
  readonly wm: {
    readonly overview: KeyCombo;
    readonly closeWindow: KeyCombo;
    readonly maximize: KeyCombo;
    readonly fullscreen: KeyCombo;
    readonly toggleFloat: KeyCombo;
    readonly quit: KeyCombo;
    readonly focusLeft: KeyCombo;
    readonly focusDown: KeyCombo;
    readonly focusUp: KeyCombo;
    readonly focusRight: KeyCombo;
    readonly moveLeft: KeyCombo;
    readonly moveDown: KeyCombo;
    readonly moveUp: KeyCombo;
    readonly moveRight: KeyCombo;
    readonly exec: readonly KeybindExec[];
    readonly lockBind: {
      readonly defaultKey: string;
      readonly altModKey: string;
      readonly cmd: readonly string[];
      readonly desc: string;
    };
  };
}

export interface ThemeConfig {
  readonly name: string;
  readonly polarity: "dark" | "light";
  readonly fonts: {
    readonly monospace: {
      readonly name: string;
    };
    readonly sizes: {
      readonly terminal: number;
    };
  };
  readonly cursor: {
    readonly name: string;
    readonly size: number;
  };
  readonly greeter: {
    readonly hideLogo: boolean;
  };
}

export interface CoreConfig {
  readonly keymaps: KeymapsConfig;
  readonly theme: ThemeConfig;
}
