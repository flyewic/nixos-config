export interface FlatpakAppConfig {
  readonly packages: readonly string[];
  readonly filesystems: readonly string[];
  readonly update: {
    readonly onActivation: boolean;
    readonly auto: {
      readonly enable: boolean;
      readonly onCalendar: string;
    };
  };
}
