{ ... }:
{
  den.aspects.zen.nixos = {
    services.flatpak.packages = [ "app.zen_browser.zen" ];
  };
}
