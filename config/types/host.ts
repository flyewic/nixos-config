import type { DenHostConfig } from "../../tools/generated/den-host.d.ts";
import type { RiggProfile } from "./gaming.ts";

export type Compositor = "umbriel" | "hyprland" | "niri" | "river";

export type HostSpec = Omit<
  DenHostConfig,
  "compositor" | "hjem" | "home-manager" | "nix-maid" | "wsl"
> & {
  readonly hostName: string;
  readonly compositor?: Compositor | null;
};

export interface HostExtras {
  readonly prime?: {
    readonly nvidiaBusId: string;
    readonly intelBusId: string;
    readonly amdgpuBusId: string;
  };
  readonly limineFontScale?: string;
  readonly lowBatteryKanshiProfile?: string;
  readonly kanshiConfig?: string;
  readonly rigg?: {
    readonly defaultProfiles: readonly string[];
    readonly profiles: Readonly<Record<string, RiggProfile>>;
  };
  readonly vmVariant?: {
    readonly memorySize: number;
    readonly cores: number;
    readonly diskSize: number;
  };
}
