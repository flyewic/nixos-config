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
        type = lib.types.nullOr lib.types.str;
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
    };
  };

  # Shared host behavior driven by typed host metadata.
  flakeConfig = config;

  hostDefaults =
    { host, ... }:
    {
      includes = lib.optional (
        host.compositor != null && den.aspects ? ${host.compositor}
      ) den.aspects.${host.compositor};

      nixos =
        { config, ... }:
        let
          osConfig = config;
        in
        {
          assertions = lib.optional (host.compositor != null) {
            assertion = den.aspects ? ${host.compositor};
            message = "Host '${host.name}' sets compositor = \"${host.compositor}\", which is not a defined den aspect.";
          };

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
