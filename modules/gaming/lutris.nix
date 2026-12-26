{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.lutris.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.lutris ];
  };
}
