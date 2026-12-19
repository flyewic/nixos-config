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
          pkgs.just
          pkgs.nh
        ];
      };
    };
}
