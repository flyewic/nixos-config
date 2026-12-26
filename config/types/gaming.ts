export interface RiggProfile {
  readonly systemdScope?: boolean;
  readonly mangohud?: boolean;
  readonly gamescope?: {
    readonly enabled: boolean;
    readonly hdr?: boolean;
    readonly extraArgs?: readonly string[];
  };
  readonly unsetEnv?: readonly string[];
  readonly env?: Readonly<Record<string, string>>;
}

export interface RiggAppConfig {
  readonly savesDir: string;
  readonly enableBuiltInFixes: boolean;
  readonly enableSteamCompatTool: boolean;
  readonly wireSteamCompatTools: boolean;
  readonly defaultProfiles: readonly string[];
  readonly defaultRunner: string;
  readonly runnerDescription: string;
  readonly profiles: Readonly<Record<string, RiggProfile>>;
}
