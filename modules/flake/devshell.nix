{ inputs, ... }:
{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      # Admin-machine tooling for non-NixOS checkouts (e.g., CachyOS) and
      # initial provisioning with nixos-anywhere.
      devShells.default = pkgs.mkShell {
        packages = [
          config.treefmt.build.wrapper
          inputs.nixos-anywhere.packages.${system}.default
          inputs.malm.packages.${system}.malm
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
