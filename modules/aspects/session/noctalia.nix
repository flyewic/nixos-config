{ config, lib, ... }:
let
  user = config.identity.username;
in
{
  den.aspects.noctalia.nixos =
    { config, pkgs, ... }:
    let
      xdgFiles = config.hjem.users.${user}.xdg.config.files;
      paletteName = if config ? kroma then config.kroma.name else "dark-discord";
      watchFiles = [
        "noctalia/config.toml"
        "noctalia/klang.toml"
        "noctalia/palettes/${paletteName}.json"
      ];
    in
    {
      services.upower.enable = true;
      xdg.sounds.enable = true;
      environment.systemPackages = [ pkgs.noctalia ];

      systemd.user.services.noctalia = {
        description = "Noctalia Wayland Shell";
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        # Expose system binaries so Noctalia plugins and launcher actions find them.
        path = [ "/run/current-system/sw" ];
        # Restart Noctalia automatically when its declarative config or palette changes.
        restartTriggers = lib.concatMap (f: lib.optional (xdgFiles ? ${f}) xdgFiles.${f}.source) watchFiles;
        serviceConfig = {
          ExecStart = "${pkgs.noctalia}/bin/noctalia";
          Restart = "on-failure";
          RestartSec = 3;
        };
      };
    };
}
