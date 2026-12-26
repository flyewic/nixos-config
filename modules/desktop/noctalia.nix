{ config, lib, ... }:
let
  user = config.identity.username;
  noctaliaCfg = (builtins.fromJSON (builtins.readFile ../../config/generated/apps.json)).noctalia;
in
{
  den.aspects.noctalia = {
    # type: nixos :: NixosModule
    nixos =
      { config, ... }:
      let
        xdgFiles = config.hjem.users.${user}.xdg.config.files;
        paletteName = if config ? kroma then config.kroma.name else "dark-discord";
        watchFiles = [
          "noctalia/config.toml"
          "noctalia/palettes/${paletteName}.json"
        ];
      in
      {
        services.upower.enable = true;
        programs.noctalia = {
          enable = true;
          systemd.enable = true;
        };

        systemd.user.services.noctalia = {
          # Expose system binaries so Noctalia plugins and launcher actions find them.
          path = [ "/run/current-system/sw" ];
          # Restart Noctalia automatically when its declarative config or palette changes.
          restartTriggers = lib.concatMap (f: lib.optional (xdgFiles ? ${f}) xdgFiles.${f}.source) watchFiles;
          serviceConfig.RestartSec = 3;
        };
      };

    # type: hjem :: HjemModule
    hjem =
      { config, options, ... }:
      let
        pluginWidgets = map (id: "${id}:bar") (
          config.kroma.targets.noctalia.extraConfig.plugins.enabled or [ ]
        );
      in
      {
        config = {
          hjemRelink.hooks.noctalia = {
            patterns = [
              "*/.config/noctalia/*"
              "*/.local/share/noctalia/*"
            ];
            command = ''
              if systemctl --user is-active --quiet noctalia.service 2>/dev/null; then
                if systemctl --user restart noctalia.service; then
                  echo "hjem-relink: restarted noctalia"
                else
                  echo "hjem-relink: failed to restart noctalia" >&2
                fi
              fi
            '';
          };
        }
        // lib.optionalAttrs (options ? kroma) {
          kroma.targets.noctalia = {
            manageConfig = true;
            extraConfig = {
              inherit (noctaliaCfg) shell idle;
              wallpaper = noctaliaCfg.wallpaper // {
                fill_color = lib.mkIf (config.kroma.palette != null) config.kroma.palette.semanticWithHash.bg;
              };
              bar.default.end =
                noctaliaCfg.bar.endBeforePlugins ++ pluginWidgets ++ noctaliaCfg.bar.endAfterPlugins;
            };
          };
        };
      };
  };
}
