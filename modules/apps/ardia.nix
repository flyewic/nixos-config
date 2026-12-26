{ inputs, ... }:
{
  flake-file.inputs.ardia = {
    url = "github:ardia-browser/ardia";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # type: nixos :: NixosModule
  den.aspects.ardia.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.ardia.packages.${pkgs.stdenv.hostPlatform.system}.ardia
      ];
    };
}
