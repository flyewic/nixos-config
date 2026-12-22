{ inputs, ... }:
{
  den.aspects.nix = {
    nixos =
      { pkgs, ... }:
      {
        nixpkgs.hostPlatform = "x86_64-linux";
        nixpkgs.config.allowUnfree = true;
        environment.sessionVariables.NIXPKGS_ALLOW_UNFREE = "1";
        nix.package = pkgs.lixPackageSets.latest.lix;
        nixpkgs.overlays = [
          (_final: prev: {
            inherit (prev.lixPackageSets.latest)
              nix-eval-jobs
              nix-fast-build
              ;
          })
        ];
        nix.settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          # Parallel derivation builds and faster substituter downloads.
          max-jobs = "auto";
          http-connections = 50;
          nar-buffer-size = 134217728; # 128 MiB (Lix buffer setting)
          builders-use-substitutes = true;
          # Flake-only: no channels. Without this the default NIX_PATH points at
          # /nix/var/nix/profiles/per-user/root/channels, which is never created,
          # so every nix command warns. Point <nixpkgs> at the pinned input instead.
          nix-path = [ "nixpkgs=${inputs.nixpkgs.outPath}" ];
        };
        # Keep interactive UI, audio, and gaming responsive while nix-daemon builds.
        nix.daemonCPUSchedPolicy = "idle";
        nix.daemonIOSchedClass = "idle";
        nix.channel.enable = false;
        # Deduplicate /nix/store weekly in the background instead of slowing down switches.
        nix.optimise = {
          automatic = true;
          dates = [ "weekly" ];
        };
        # Skip NixOS manual and man-db cache generation to speed up builds and activation.
        documentation.nixos.enable = false;
        documentation.man.cache.enable = false;
        # nh clean is the collector. These settings are the fallback if nh is dropped.
        nix.gc = {
          automatic = false;
          dates = "weekly";
          options = "--delete-older-than 14d";
        };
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
