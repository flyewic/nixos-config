{ inputs, ... }:
{
  flake-file.inputs.ambxst = {
    url = "github:Axenide/Ambxst";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Installs Ambxst so you can run `ambxst` to try it out without conflicting
  # with Noctalia's user service.
  # type: nixos :: NixosModule
  den.aspects.ambxst.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.ambxst.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
      programs.gpu-screen-recorder.enable = true;
    };
}
