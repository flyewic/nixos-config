{ ... }:
{
  # type: perSystem :: PerSystemFn
  perSystem =
    {
      config,
      inputs',
      pkgs,
      ...
    }:
    {
      # Admin-machine tooling for non-NixOS checkouts (e.g., CachyOS) and
      # initial provisioning with nixos-anywhere.
      devShells.default = pkgs.mkShellNoCC {
        packages = [
          config.treefmt.build.wrapper
          inputs'.nixos-anywhere.packages.default
          inputs'.malm.packages.malm
          pkgs.nh
          pkgs.bun
          pkgs.typescript
          pkgs.nixf-diagnose
          config.packages.tix
          pkgs.nvfetcher
          pkgs.watchexec
          pkgs.nix-eval-jobs
          pkgs.nix-fast-build
        ];
      };
    };
}
