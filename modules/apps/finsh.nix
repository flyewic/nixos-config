{ inputs, ... }:
{
  flake-file.inputs.finsh = {
    url = "github:flyewic/finsh";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # type: nixos :: NixosModule
  den.aspects.finsh.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.finsh.packages.${pkgs.stdenv.hostPlatform.system}.finsh
      ];
    };
}
