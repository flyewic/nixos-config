// Auto-generated from modules/core/identity.nix via `malm run gen-types`.
// Do not edit by hand.

export type IdentityConfig = {
  /**
   * SSH public keys allowed to log in as root and as the primary user.
   * Used by `nh os switch --target-host` and `nixos-anywhere`.
   */
  readonly adminAuthorizedKeys?: readonly string[];
  readonly git?: {
    readonly email?: string;
    readonly name?: string;
  };
  readonly keyboard?: {
    readonly layout?: string;
    readonly variant?: string;
  };
  /** Default NixOS stateVersion. Hosts installed later override this. */
  readonly stateVersion?: string;
  /** Default timezone when a host does not set its own. */
  readonly timeZone?: string;
  /** Primary normal user account across hosts. */
  readonly username?: string;
};
