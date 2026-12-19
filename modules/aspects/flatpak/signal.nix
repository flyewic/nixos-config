{ ... }:
{
  den.aspects.signal.nixos = {
    services.flatpak.packages = [ "org.signal.Signal" ];
  };
}
