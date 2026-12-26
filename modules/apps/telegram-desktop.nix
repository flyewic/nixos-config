{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.telegram-desktop.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.telegram-desktop ];
  };
}
