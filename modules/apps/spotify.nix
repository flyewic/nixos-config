{ ... }:
{
  den.aspects.spotify.nixos = {
    services.flatpak.packages = [ "com.spotify.Client" ];
  };
}
