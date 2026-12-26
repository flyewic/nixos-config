{ ... }:
{
  den.aspects.river = {
    nixos = {
      programs.river-classic = {
        enable = true;
        extraPackages = [ ];
      };
    };

    # type: hjem :: HjemModule
    hjem =
      { config, pkgs, ... }:
      {
        xdg.config.files."river/init".source = pkgs.writeScript "river-init" (
          config.splice.renderFile ./river/init
        );

        hjemRelink.hooks.river = {
          patterns = [ "*/.config/river/*" ];
          command = ''
            river_init="''${XDG_CONFIG_HOME:-$HOME/.config}/river/init"
            if [ "''${XDG_CURRENT_DESKTOP:-}" = "river" ] && [ -x "$river_init" ]; then
              if "$river_init"; then
                echo "hjem-relink: reloaded river"
              else
                echo "hjem-relink: failed to reload river" >&2
              fi
            fi
          '';
        };
      };
  };
}
