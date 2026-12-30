{ config, lib, ... }:
let
  inherit (config.flake.lib) Display;

  # type: renderMonitors :: { _: HostDisplay } -> string
  renderMonitors =
    displays:
    lib.concatStringsSep "\n\n" (
      lib.mapAttrsToList (
        name: d:
        let
          vrrLine =
            if d.vrr == "always" then
              [ "    variable-refresh-rate" ]
            else if d.vrr == "on-demand" then
              [ "    variable-refresh-rate on-demand=true" ]
            else
              [ ];
          lines = [
            ''output "${name}" {''
            "    mode \"${Display.mode d}\""
            "    scale ${toString d.scale}"
            "    position x=${toString (Display.x d)} y=${toString (Display.y d)}"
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
          # type: host :: { displays: { _: HostDisplay }, niri: { modKey: string | null, disableCursorPlane: bool, ... }, ... }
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
