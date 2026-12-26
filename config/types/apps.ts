import type { AgentsAppConfig } from "./agents.ts";
import type { FuzzelAppConfig, NoctaliaAppConfig } from "./desktop.ts";
import type { ZedAppConfig } from "./editors.ts";
import type { RiggAppConfig } from "./gaming.ts";
import type { FlatpakAppConfig } from "./services.ts";
import type { StarshipAppConfig } from "./shells.ts";
import type { AlacrittyAppConfig, FootAppConfig, GhosttyAppConfig, KittyAppConfig } from "./terminals.ts";

export interface AppsConfig {
  readonly zed: ZedAppConfig;
  readonly noctalia: NoctaliaAppConfig;
  readonly alacritty: AlacrittyAppConfig;
  readonly foot: FootAppConfig;
  readonly ghostty: GhosttyAppConfig;
  readonly kitty: KittyAppConfig;
  readonly fuzzel: FuzzelAppConfig;
  readonly starship: StarshipAppConfig;
  readonly agents: AgentsAppConfig;
  readonly rigg: RiggAppConfig;
  readonly flatpak: FlatpakAppConfig;
}
