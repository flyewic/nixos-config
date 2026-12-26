{ lib, ... }:
let
  # type: renderMonitors :: { _: HostDisplay } -> string
  renderMonitors =
    displays:
    lib.concatStringsSep "\n\n" (
      lib.mapAttrsToList (
        name: d:
        let
          x = toString (builtins.elemAt d.position 0);
          y = toString (builtins.elemAt d.position 1);
        in
        ''
          hl.monitor({
              output = "${name}",
              mode = "${toString d.width}x${toString d.height}@${toString d.refresh}",
              position = "${x}x${y}",
              scale = ${toString d.scale},
          })''
      ) displays
    );
in
{
  den.schema.host.imports = [
    {
      options.hyprland = {
        mod = lib.mkOption {
          type = lib.types.str;
          default = "SUPER";
          description = "Primary modifier key for Hyprland bindings.";
        };

        monitor = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional Hyprland Lua monitor block appended to config.";
        };
      };
    }
  ];

  den.aspects.hyprland = {
    includes = [
      (
        {
          # type: host :: DenHost
          host,
          ...
        }:
        {
          hjem.splice.vars.hyprland = lib.mkDefault (
            host.hyprland
            // lib.optionalAttrs (host.hyprland.monitor == null && host.displays != { }) {
              monitor = renderMonitors host.displays;
            }
          );
        }
      )
    ];

    nixos = {
      programs.hyprland = {
        enable = true;
        # start-hyprland routes the session through UWSM. Without this the
        # uwsm systemd units are absent and the session exits immediately.
        withUWSM = true;
      };
    };

    hjem = {
      splice.xdgConfigFiles."hypr/hyprland.lua" = ./hyprland/config.lua;

      hjemRelink.hooks.hyprland = {
        patterns = [ "*/.config/hypr/*" ];
        command = ''
          if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
            if hyprctl reload >/dev/null; then
              echo "hjem-relink: reloaded hyprland"
            else
              echo "hjem-relink: failed to reload hyprland" >&2
            fi
          fi
        '';
      };
    };
  };
}
