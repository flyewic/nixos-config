{ inputs, ... }:
{
  flake-file.inputs.malm = {
    url = "github:flyewic/malm";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.malm.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.malm.packages.${pkgs.stdenv.hostPlatform.system}.malm
      ];
    };
}
