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
          vrrLine =
            if d.vrr == "always" then
              [ "    variable-refresh-rate" ]
            else if d.vrr == "on-demand" then
              [ "    variable-refresh-rate on-demand=true" ]
            else
              [ ];
          lines = [
            ''output "${name}" {''
            "    mode \"${toString d.width}x${toString d.height}@${toString d.refresh}\""
            "    scale ${toString d.scale}"
            "    position x=${x} y=${y}"
          ]
          ++ vrrLine
          ++ [ "}" ];
        in
        lib.concatStringsSep "\n" lines
      ) displays
    );
in
{
  den.schema.host.imports = [
    {
      options.niri = {
        modKey = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional Niri mod-key override (e.g., \"Alt\" for VMs).";
        };

        disableCursorPlane = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Disable Niri hardware cursor plane (fixes flipped/double cursor under QEMU virgl).";
        };
      };
    }
  ];

  den.aspects.niri = {
    includes = [
      (
        {
          # type: host :: DenHost
          host,
          ...
        }:
        {
          hjem.splice.vars = {
            niri = lib.mkDefault host.niri;
          }
          // lib.optionalAttrs (host.displays != { }) {
            niriMonitors = lib.mkDefault (renderMonitors host.displays);
          };
        }
      )
    ];

    nixos = {
      programs.niri = {
        enable = true;
        useNautilus = false;
      };
    };

    hjem = {
      splice.xdgConfigFiles."niri/config.kdl" = ./niri/config.kdl;

      hjemRelink.hooks.niri = {
        patterns = [ "*/.config/niri/*" ];
        command = ''
          if [ -n "''${NIRI_SOCKET:-}" ] && command -v niri >/dev/null 2>&1; then
            if niri msg action load-config-file; then
              echo "hjem-relink: reloaded niri"
            else
              echo "hjem-relink: failed to reload niri" >&2
            fi
          fi
        '';
      };
    };
  };
}
