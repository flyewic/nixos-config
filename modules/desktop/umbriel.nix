{ config, lib, ... }:
let
  user = config.identity.username;
  inherit (config.flake.lib) Display;

  # type: renderMonitors :: { _: HostDisplay } -> string
  renderMonitors =
    displays:
    lib.concatStringsSep "\n\n" (
      lib.mapAttrsToList (
        name: d:
        let
          pos = "[${Display.pos ", " d}]";
          umbrielVrr =
            if d.vrr == "off" then
              "disabled"
            else if d.vrr == "on-demand" then
              "fullscreen"
            else
              d.vrr;
          lines = [
            "[output.${name}]"
            ''mode = "${Display.mode d}"''
            "position = ${pos}"
            "scale = ${toString d.scale}"
          ]
          ++ lib.optional (d.vrr != null) ''vrr = "${umbrielVrr}"'';
        in
        lib.concatStringsSep "\n" lines
      ) displays
    );
in
{
  den.schema.host.imports = [
    {
      options.umbriel = {
        modKey = lib.mkOption {
          type = lib.types.enum [
            "Super"
            "Alt"
            "Ctrl"
            "Shift"
          ];
          default = "Super";
          description = "Primary modifier key for Umbriel bindings.";
        };

        hardwareCursor = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable hardware cursor plane (set false under QEMU virgl).";
        };
      };
    }
  ];

  den.aspects.umbriel = {
    includes = [
      (
        {
          # type: host :: { displays: { _: HostDisplay }, umbriel: { modKey: string, hardwareCursor: bool, ... }, ... }
          host,
          ...
        }:
        {
          hjem.splice.vars = {
            umbriel = lib.mkDefault host.umbriel;
          }
          // lib.optionalAttrs (host.displays != { }) {
            umbrielMonitors = lib.mkDefault (renderMonitors host.displays);
          };
        }
      )
    ];

    # type: nixos :: NixosModule
    nixos =
      { config, pkgs, ... }:
      {
        programs.umbriel.enable = true;

        # Live-reload Umbriel whenever its config or kroma theme changes on `nh os switch`.
        systemd.user.services.umbriel-reload =
          let
            xdgFiles = config.hjem.users.${user}.xdg.config.files;
          in
          {
            description = "Reload Umbriel config after NixOS switch";
            after = [ "umbriel-session.target" ];
            wantedBy = [ "umbriel-session.target" ];
            reloadTriggers = lib.concatMap (f: lib.optional (xdgFiles ? ${f}) xdgFiles.${f}.source) [
              "umbriel/config.toml"
              "umbriel/kroma.toml"
              "umbriel/chord.toml"
            ];
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
              ExecStart = "${pkgs.coreutils}/bin/true";
              ExecReload = "-${config.programs.umbriel.package}/bin/umbriel msg config-reload";
            };
          };
      };

    # type: hjem :: HjemModule
    hjem =
      { options, ... }:
      {
        config =
          lib.optionalAttrs (options ? kroma) {
            kroma.targets.umbriel.enable = true;
          }
          // {
            chord.targets.umbriel.enable = true;
            splice.xdgConfigFiles."umbriel/config.toml" = ./umbriel/config.toml;

            hjemRelink.hooks.umbriel = {
              patterns = [ "*/.config/umbriel/*" ];
              command = ''
                if command -v umbriel >/dev/null 2>&1 && pgrep -xu "$(id -u)" umbriel >/dev/null 2>&1; then
                  if umbriel msg config-reload; then
                    echo "hjem-relink: reloaded umbriel"
                  else
                    echo "hjem-relink: failed to reload umbriel" >&2
                  fi
                fi
              '';
            };
          };
      };
  };
}
