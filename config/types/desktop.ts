export interface FuzzelAppConfig {
  readonly border: {
    readonly width: number;
    readonly radius: number;
  };
}

export interface NoctaliaIdleRule {
  readonly enabled: boolean;
  readonly action: "lock" | "screen_off" | "lock_and_suspend" | "suspend";
  readonly timeout: number;
}

export interface NoctaliaAppConfig {
  readonly shell: {
    readonly setup_wizard_enabled: boolean;
  };
  readonly idle: {
    readonly behavior: {
      readonly lock: NoctaliaIdleRule;
      readonly "screen-off": NoctaliaIdleRule;
      readonly "lock-and-suspend": NoctaliaIdleRule;
    };
  };
  readonly wallpaper: {
    readonly enabled: boolean;
    readonly fill_mode: "crop" | "fit" | "stretch" | "center" | "tile";
    readonly directory: string;
  };
  readonly bar: {
    readonly endBeforePlugins: readonly string[];
    readonly endAfterPlugins: readonly string[];
  };
}
