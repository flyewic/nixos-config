{ config, ... }:
let
  user = config.identity.username;
in
{
  den.aspects.steam.nixos = {
    nixpkgs.config.allowUnfree = true;
    programs.gamemode.enable = true;
    programs.steam = {
      enable = true;
      gamescopeSession.enable = true;
    };
    # Library path is /var/games from the desktop disko layout.
    systemd.tmpfiles.rules = [ "d /var/games 0755 ${user} users -" ];
  };
}
