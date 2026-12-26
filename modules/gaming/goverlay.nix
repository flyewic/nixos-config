{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.goverlay.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.goverlay ];
  };
}
