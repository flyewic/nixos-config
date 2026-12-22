{ inputs, ... }:
{
  flake-file.inputs.finsh = {
    url = "github:flyewic/finsh";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.finsh.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.finsh.packages.${pkgs.stdenv.hostPlatform.system}.finsh
      ];
    };
}
