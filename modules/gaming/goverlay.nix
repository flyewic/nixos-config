{ ... }:
{
  den.aspects.goverlay.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.goverlay ];
  };
}
