// Auto-generated from den.schema.host via `malm run gen-types`.
// Do not edit by hand.

export type DenHostConfig = {
  /** Wayland compositor aspect to enable on this host. */
  readonly compositor?: string | null;
  /** Host monitor definitions shared across compositors (umbriel/niri/hyprland) and rigg. */
  readonly displays?: Readonly<Record<string, {
    /** Whether this display supports HDR. */
    readonly hdr?: boolean;
    /** Vertical resolution in pixels. */
    readonly height: number;
    /** Output [x y] position in logical layout coordinates. */
    readonly position?: readonly number[];
    /** Mark this monitor as the primary gaming display (used by rigg/gamescope). */
    readonly primary?: boolean;
    /** Refresh rate in Hz (e.g. 165 or 165.002). */
    readonly refresh: number;
    /** Compositor output scale factor. */
    readonly scale?: number;
    /** Variable refresh rate mode for compositors. */
    readonly vrr?: "off" | "on-demand" | "always" | null;
    /** Horizontal resolution in pixels. */
    readonly width: number;
  }>>;
  /** Whether this host uses the NVIDIA driver. */
  readonly hasNvidia?: boolean;
  readonly hjem?: {
    readonly enable?: boolean;
    readonly module?: unknown;
  };
  readonly "home-manager"?: {
    readonly enable?: boolean;
    readonly module?: unknown;
  };
  readonly hyprland?: {
    /** Primary modifier key for Hyprland bindings. */
    readonly mod?: string;
    /** Optional Hyprland Lua monitor block appended to config. */
    readonly monitor?: string | null;
  };
  /** Whether this host is a laptop (battery/power-profiles-daemon). */
  readonly isLaptop?: boolean;
  /** Whether this host uses NVIDIA PRIME offload. */
  readonly isPrimeOffload?: boolean;
  /** Whether this host is a QEMU/KVM guest VM. */
  readonly isVm?: boolean;
  readonly keyboard?: {
    /** XKB keyboard layout for this host. */
    readonly layout?: string;
    /** XKB keyboard variant for this host. */
    readonly variant?: string;
  };
  readonly niri?: {
    /** Disable Niri hardware cursor plane (fixes flipped/double cursor under QEMU virgl). */
    readonly disableCursorPlane?: boolean;
    /** Optional Niri mod-key override (e.g., "Alt" for VMs). */
    readonly modKey?: string | null;
  };
  readonly "nix-maid"?: {
    readonly enable?: boolean;
    readonly module?: unknown;
  };
  /** Host timezone. Defaults to identity.timeZone. */
  readonly timeZone?: string | null;
  readonly umbriel?: {
    /** Enable hardware cursor plane (set false under QEMU virgl). */
    readonly hardwareCursor?: boolean;
    /** Primary modifier key for Umbriel bindings. */
    readonly modKey?: "Super" | "Alt" | "Ctrl" | "Shift";
  };
  readonly wsl?: {
    /** Whether to enable Enable WSL on this host. */
    readonly enable?: boolean;
    /** The NixOS-WSL module */
    readonly module?: unknown;
  };
};
