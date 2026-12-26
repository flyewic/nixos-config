{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.faugus.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs."faugus-launcher" ];
  };
}
