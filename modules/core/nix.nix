{ inputs, ... }:
{
  flake-file.inputs.determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";

  den.aspects.nix = {
    # type: nixos :: NixosModule
    nixos =
      { ... }:
      {
        imports = [ inputs.determinate.nixosModules.default ];

        nixpkgs.hostPlatform = "x86_64-linux";
        nixpkgs.config.allowUnfree = true;
        environment.sessionVariables.NIXPKGS_ALLOW_UNFREE = "1";

        # Pin `nixpkgs` flake registry to this repo's input instead of
        # Determinate's default nixpkgs-weekly tarball.
        nix.registry.nixpkgs.flake = inputs.nixpkgs;

        nix.settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          # Parallel derivation builds and faster substituter downloads.
          max-jobs = "auto";
          http-connections = 50;
          builders-use-substitutes = true;
          connect-timeout = 5;
          fallback = true;
          extra-substituters = [ "https://nix-community.cachix.org" ];
          extra-trusted-public-keys = [
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          ];
          # Flake-only: no channels. Without this the default NIX_PATH points at
          # /nix/var/nix/profiles/per-user/root/channels, which is never created,
          # so every nix command warns. Point <nixpkgs> at the pinned input instead.
          nix-path = [ "nixpkgs=${inputs.nixpkgs.outPath}" ];
        };
        # Keep interactive UI, audio, and gaming responsive while nix-daemon builds
        # without starving it under scx_lavd (SCHED_IDLE stalls daemon IPC during eval).
        nix.daemonCPUSchedPolicy = "batch";
        nix.daemonIOSchedClass = "best-effort";
        nix.daemonIOSchedPriority = 5;
        nix.channel.enable = false;
        # Deduplicate /nix/store weekly in the background instead of slowing down switches.
        nix.optimise = {
          automatic = true;
          dates = [ "weekly" ];
        };
        # Skip NixOS manual and man-db cache generation to speed up builds and activation.
        documentation.nixos.enable = false;
        documentation.man.cache.enable = false;
      };

    hjem = {
      xdg.config.files."nixpkgs/config.nix".text = ''
        {
          allowUnfree = true;
        }
      '';
    };
  };
}
