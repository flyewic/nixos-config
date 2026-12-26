{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.mangohud.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.mangohud ];
    programs.steam.extraPackages = [ pkgs.mangohud ];
  };
}
