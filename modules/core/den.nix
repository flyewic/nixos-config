{
  config,
  den,
  inputs,
  lib,
  ...
}:
let
  hostFields = {
    options = {
      timeZone = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Host timezone. Defaults to identity.timeZone.";
      };

      compositor = lib.mkOption {
        type = lib.types.nullOr (
          lib.types.enum [
            "hyprland"
            "niri"
            "river"
            "umbriel"
          ]
        );
        default = null;
        description = "Wayland compositor aspect to enable on this host.";
      };

      displays = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              primary = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Mark this monitor as the primary gaming display (used by rigg/gamescope).";
              };
              width = lib.mkOption {
                type = lib.types.ints.u32;
                description = "Horizontal resolution in pixels.";
              };
              height = lib.mkOption {
                type = lib.types.ints.u32;
                description = "Vertical resolution in pixels.";
              };
              refresh = lib.mkOption {
                type = lib.types.number;
                description = "Refresh rate in Hz (e.g. 165 or 165.002).";
              };
              position = lib.mkOption {
                type = lib.types.addCheck (lib.types.listOf lib.types.int) (p: builtins.length p == 2);
                default = [
                  0
                  0
                ];
                description = "Output [x y] position in logical layout coordinates.";
              };
              scale = lib.mkOption {
                type = lib.types.number;
                default = 1;
                description = "Compositor output scale factor.";
              };
              vrr = lib.mkOption {
                type = lib.types.nullOr (
                  lib.types.enum [
                    "off"
                    "on-demand"
                    "always"
                  ]
                );
                default = null;
                description = "Variable refresh rate mode for compositors.";
              };
              hdr = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Whether this display supports HDR.";
              };
            };
          }
        );
        default = { };
        description = "Host monitor definitions shared across compositors (umbriel/niri/hyprland) and rigg.";
      };

      keyboard = {
        layout = lib.mkOption {
          type = lib.types.str;
          default = config.identity.keyboard.layout;
          description = "XKB keyboard layout for this host.";
        };

        variant = lib.mkOption {
          type = lib.types.str;
          default = config.identity.keyboard.variant;
          description = "XKB keyboard variant for this host.";
        };
      };

      niri = {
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

      umbriel = {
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

      hyprland = {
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
    };
  };

  renderUmbrielMonitors =
    displays:
    lib.concatStringsSep "\n\n" (
      lib.mapAttrsToList (
        name: d:
        let
          pos = "[${toString (builtins.elemAt d.position 0)}, ${toString (builtins.elemAt d.position 1)}]";
          lines = [
            "[output.${name}]"
            ''mode = "${toString d.width}x${toString d.height}@${toString d.refresh}"''
            "position = ${pos}"
            "scale = ${toString d.scale}"
          ]
          ++ lib.optional (d.vrr != null) ''vrr = "${d.vrr}"'';
        in
        lib.concatStringsSep "\n" lines
      ) displays
    );

  renderNiriMonitors =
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

  renderHyprlandMonitors =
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

  # Shared host behavior driven by typed host metadata.
  flakeConfig = config;

  hostDefaults =
    { host, ... }:
    {
      includes = lib.optional (host.compositor != null) den.aspects.${host.compositor};

      nixos =
        { config, pkgs, ... }:
        let
          osConfig = config;
          user = flakeConfig.identity.username;
          canHjemRelink =
            (osConfig ? hjem)
            && osConfig.hjem.linker != null
            && osConfig.hjem.linker == osConfig.hjem.cli.package
            && (osConfig.hjem.users ? ${user})
            && osConfig.hjem.users.${user}.enable;
          hjemUser = osConfig.hjem.users.${user};
          hjemLib = import "${inputs.hjem}/lib.nix" { inherit lib pkgs; };
          hjemPrefix =
            if builtins.isAttrs osConfig.hjem.linkerOptions && osConfig.hjem.linkerOptions ? prefix then
              osConfig.hjem.linkerOptions.prefix
            else
              ".backup-";
          hjemManifest = pkgs.writeText "manifest-${hjemUser.user}.json" (
            builtins.toJSON {
              version = 3;
              files =
                lib.concatMap
                  (filesAttr: map hjemLib.fileToJson (lib.filter (x: x.enable) (builtins.attrValues filesAttr)))
                  [
                    hjemUser.files
                    hjemUser.xdg.cache.files
                    hjemUser.xdg.config.files
                    hjemUser.xdg.data.files
                    hjemUser.xdg.state.files
                  ];
            }
          );
          hjemRelink = pkgs.writeShellApplication {
            name = "hjem-relink";
            runtimeInputs = [
              osConfig.systemd.package
              pkgs.coreutils
              pkgs.gnused
              pkgs.jq
              pkgs.procps
            ];
            text = ''
              force_reload=0
              for arg in "$@"; do
                case "$arg" in
                  --reload) force_reload=1 ;;
                  -h|--help)
                    echo "Usage: hjem-relink [--reload]"
                    echo "Relink Hjem user files for ${hjemUser.user} and reload affected desktop services."
                    exit 0
                    ;;
                  *)
                    echo "hjem-relink: unknown argument: $arg" >&2
                    exit 2
                    ;;
                esac
              done

              if [ "$(id -un)" != "${hjemUser.user}" ]; then
                echo "hjem-relink: must be run as ${hjemUser.user}" >&2
                exit 1
              fi

              manifest="${hjemManifest}"
              state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/hjem"
              state_file="$state_dir/relink-manifest.json"
              sys_state="/var/lib/hjem/manifest-${hjemUser.user}.json"

              is_valid_manifest() {
                [ -r "$1" ] && jq -e 'type == "object" and ((.files // []) | type == "array")' "$1" >/dev/null 2>&1
              }

              mkdir -p "$state_dir"

              if [ -e "$state_file" ] && ! is_valid_manifest "$state_file"; then
                rm -f "$state_file"
              fi

              if is_valid_manifest "$sys_state"; then
                if [ ! -e "$state_file" ]; then
                  install -m 644 "$sys_state" "$state_file"
                elif [ "$sys_state" -nt "$state_file" ]; then
                  tmp_state="$(mktemp "$state_dir/.relink-state.XXXXXX")"
                  jq -n --slurpfile relink "$state_file" --slurpfile sys "$sys_state" '
                    def by_target: (.files // []) | map({(.target): .}) | add // {};
                    ($sys[0] + {
                      files: ((($relink[0] | by_target) * ($sys[0] | by_target)) | to_entries | map(.value))
                    })
                  ' > "$tmp_state"
                  install -m 644 "$tmp_state" "$state_file"
                  rm -f "$tmp_state"
                fi
              fi

              changed=""
              if is_valid_manifest "$state_file"; then
                changed="$(jq -rn --slurpfile old "$state_file" --slurpfile new "$manifest" '
                  def by_target: (.files // []) | map({(.target): .}) | add // {};
                  ($old[0] | by_target) as $o |
                  ($new[0] | by_target) as $n |
                  (($o | keys) + ($n | keys) | unique)[] |
                  select($o[.] != $n[.])
                ')"
              else
                changed="$(jq -r '(.files // [])[].target' "$manifest")"
              fi

              if [ -z "$changed" ]; then
                echo "hjem-relink: no config file changes"
              else
                echo "hjem-relink: updating:"
                printf '%s\n' "$changed" | sed 's|^|  |'
              fi

              "${lib.getExe osConfig.hjem.cli.package}" activate \
                --manifest "$manifest" \
                --state "$state_file" \
                --prefix ${lib.escapeShellArg hjemPrefix}

              reload_umbriel=0
              reload_niri=0
              reload_hypr=0
              reload_river=0
              reload_noctalia=0

              if [ "$force_reload" -eq 1 ]; then
                reload_umbriel=1
                reload_niri=1
                reload_hypr=1
                reload_river=1
                reload_noctalia=1
              elif [ -n "$changed" ]; then
                while IFS= read -r path; do
                  case "$path" in
                    */.config/umbriel/*) reload_umbriel=1 ;;
                    */.config/niri/*) reload_niri=1 ;;
                    */.config/hypr/*) reload_hypr=1 ;;
                    */.config/river/*) reload_river=1 ;;
                    */.config/noctalia/*|*/.local/share/noctalia/*) reload_noctalia=1 ;;
                  esac
                done <<< "$changed"
              fi

              if [ "$reload_umbriel" -eq 1 ] && command -v umbriel >/dev/null 2>&1 && pgrep -xu "$(id -u)" umbriel >/dev/null 2>&1; then
                if umbriel msg config-reload; then
                  echo "hjem-relink: reloaded umbriel"
                else
                  echo "hjem-relink: failed to reload umbriel" >&2
                fi
              fi

              if [ "$reload_niri" -eq 1 ] && [ -n "''${NIRI_SOCKET:-}" ] && command -v niri >/dev/null 2>&1; then
                if niri msg action load-config-file; then
                  echo "hjem-relink: reloaded niri"
                else
                  echo "hjem-relink: failed to reload niri" >&2
                fi
              fi

              if [ "$reload_hypr" -eq 1 ] && [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
                if hyprctl reload >/dev/null; then
                  echo "hjem-relink: reloaded hyprland"
                else
                  echo "hjem-relink: failed to reload hyprland" >&2
                fi
              fi

              river_init="''${XDG_CONFIG_HOME:-$HOME/.config}/river/init"
              if [ "$reload_river" -eq 1 ] && [ "''${XDG_CURRENT_DESKTOP:-}" = "river" ] && [ -x "$river_init" ]; then
                if "$river_init"; then
                  echo "hjem-relink: reloaded river"
                else
                  echo "hjem-relink: failed to reload river" >&2
                fi
              fi

              if [ "$reload_noctalia" -eq 1 ] && systemctl --user is-active --quiet noctalia.service 2>/dev/null; then
                if systemctl --user restart noctalia.service; then
                  echo "hjem-relink: restarted noctalia"
                else
                  echo "hjem-relink: failed to restart noctalia" >&2
                fi
              fi
            '';
          };
        in
        {
          imports = [ inputs.nix-agents.nixosModules.default ];

          system.build.hjemRelink = lib.mkIf canHjemRelink hjemRelink;

          networking.hostName = lib.mkDefault (if host.hostName != null then host.hostName else host.name);
          time.timeZone = lib.mkDefault (
            if host.timeZone != null then host.timeZone else flakeConfig.identity.timeZone
          );
          # Inject hjem-rum and nix-splice modules into every host's hjem evaluation,
          # expose live host + NixOS config facts in `splice.vars`, and allow
          # declarative files to replace stale unmanaged files.
          hjem = {
            clobberByDefault = true;
            extraModules = [
              inputs.hjem-rum.hjemModules.default
              inputs.nix-splice.hjemModules.default
              {
                splice = {
                  prefix = lib.mkDefault "nixos";
                  vars = {
                    hostName = lib.mkDefault osConfig.networking.hostName;
                    timeZone = lib.mkDefault osConfig.time.timeZone;
                    compositor = lib.mkDefault host.compositor;
                    isVm = lib.mkDefault osConfig.services.qemuGuest.enable;
                    isLaptop = lib.mkDefault osConfig.services.power-profiles-daemon.enable;
                    hasNvidia = lib.mkDefault (lib.elem "nvidia" osConfig.services.xserver.videoDrivers);
                    isPrimeOffload = lib.mkDefault (osConfig.hardware.nvidia.prime.offload.enable or false);
                    keyboard = lib.mkDefault host.keyboard;
                    displays = lib.mkDefault host.displays;
                    umbriel = lib.mkDefault host.umbriel;
                    niri = lib.mkDefault host.niri;
                    hyprland = lib.mkDefault (
                      host.hyprland
                      // lib.optionalAttrs (host.hyprland.monitor == null && host.displays != { }) {
                        monitor = renderHyprlandMonitors host.displays;
                      }
                    );
                  }
                  // lib.optionalAttrs (host.displays != { }) {
                    umbrielMonitors = lib.mkDefault (renderUmbrielMonitors host.displays);
                    niriMonitors = lib.mkDefault (renderNiriMonitors host.displays);
                  };
                };
              }
            ];
          };
        };
    };

  # Forward the host's selected compositor aspect into the user (hjem) scope.
  # Required because den.batteries.host-aspects only walks den.aspects.<host>,
  # not den.schema.host.includes (hostDefaults).
  userCompositor =
    { host, ... }:
    {
      includes = lib.optional (host.compositor != null) den.aspects.${host.compositor};
    };
in
{
  flake-file.inputs.nix-splice = {
    url = "github:flyewic/nix-splice";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.default.nixos.system.stateVersion = lib.mkDefault config.identity.stateVersion;

  # Every user uses hjem by default and receives `hjem` configs projected from
  # the host's aspect tree (`den.batteries.host-aspects`), so each aspect is
  # included once and wires both NixOS and hjem.
  den.schema.user.classes = lib.mkDefault [ "hjem" ];
  den.schema.user.includes = [
    den.batteries.host-aspects
    userCompositor
  ];

  # Hosts accept typed metadata and receive user-provided NixOS configs.
  den.schema.host.imports = [ hostFields ];
  den.schema.host.includes = [
    den.batteries.mutual-provider
    hostDefaults
  ];

  # Expose hostname aliases (e.g. `kolbo` -> `laptop-nvidia`, `bropor` -> `desktop`)
  # so bare `nh os switch` and `nixos-rebuild switch --flake .` resolve the current machine.
  flake.nixosConfigurations = lib.concatMapAttrs (
    _arch: hosts:
    lib.concatMapAttrs (
      name: host:
      lib.optionalAttrs
        (host.hostName != null && host.hostName != name && !(lib.hasPrefix "TODO" host.hostName))
        {
          ${host.hostName} = config.flake.nixosConfigurations.${name};
        }
    ) hosts
  ) config.den.hosts;
}
