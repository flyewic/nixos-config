{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.qbittorrent.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.qbittorrent ];
  };
}
