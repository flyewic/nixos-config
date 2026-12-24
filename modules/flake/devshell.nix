{ ... }:
{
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
          pkgs.nixf-diagnose
          pkgs.nvfetcher
          pkgs.watchexec
          pkgs.lixPackageSets.latest.nix-eval-jobs
          pkgs.lixPackageSets.latest.nix-fast-build
        ];
      };
    };
}
