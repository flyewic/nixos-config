{
  config,
  den,
  inputs,
  lib,
  ...
}:
let
  # Dual-purpose Display type: passes directly to `lib.types.attrsOf Display`
  # via structural subtyping while exposing display formatting/selection helpers.
  Display =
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
    // {
      # type: mode :: HostDisplay -> string
      mode = d: "${toString d.width}x${toString d.height}@${toString d.refresh}";
      # type: x :: HostDisplay -> int
      x = d: builtins.elemAt d.position 0;
      # type: y :: HostDisplay -> int
      y = d: builtins.elemAt d.position 1;
      # type: pos :: string -> HostDisplay -> string
      pos =
        sep: d:
        "${toString (builtins.elemAt d.position 0)}${sep}${toString (builtins.elemAt d.position 1)}";
      # type: refreshInt :: HostDisplay -> int
      refreshInt = d: builtins.floor (d.refresh + 0.5);
      # type: primary :: { _: HostDisplay } -> HostDisplay | null
      primary =
        displays:
        let
          entries = lib.attrValues displays;
          primaries = lib.filter (d: d.primary) entries;
        in
        if primaries != [ ] then
          builtins.head primaries
        else if entries != [ ] then
          builtins.head entries
        else
          null;
    };

  Host = {
    # type: hasAlias :: string -> DenHost -> bool
    hasAlias =
      name: host: host.hostName != null && host.hostName != name && !(lib.hasPrefix "TODO" host.hostName);
    # type: effectiveName :: DenHost -> string
    effectiveName = host: if host.hostName != null then host.hostName else host.name;
    # type: effectiveTimeZone :: Identity -> DenHost -> string
    effectiveTimeZone =
      identity: host: if host.timeZone != null then host.timeZone else identity.timeZone;
    # type: compositorAspects :: { _: any } -> DenHost -> [any]
    compositorAspects =
      aspects: host:
      lib.optional (host.compositor != null && aspects ? ${host.compositor}) aspects.${host.compositor};
  };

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

      isVm = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether this host is a QEMU/KVM guest VM.";
      };

      isLaptop = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether this host is a laptop (battery/power-profiles-daemon).";
      };

      hasNvidia = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether this host uses the NVIDIA driver.";
      };

      isPrimeOffload = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether this host uses NVIDIA PRIME offload.";
      };

      displays = lib.mkOption {
        type = lib.types.attrsOf Display;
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

  # type: hostDefaults :: HostAspectFn
  hostDefaults =
    { host, ... }:
    {
      includes = Host.compositorAspects den.aspects host;

      # type: nixos :: NixosModule
      nixos =
        { config, ... }:
        let
          osConfig = config;
        in
        {
          assertions =
            lib.optional (host.compositor != null) {
              assertion = den.aspects ? ${host.compositor};
              message = "Host '${host.name}' sets compositor = \"${host.compositor}\", which is not a defined den aspect.";
            }
            ++ [
              {
                assertion = host.isVm == osConfig.services.qemuGuest.enable;
                message = "Host '${host.name}' has isVm = ${lib.boolToString host.isVm}, which does not match services.qemuGuest.enable.";
              }
              {
                assertion = host.isLaptop == osConfig.services.power-profiles-daemon.enable;
                message = "Host '${host.name}' has isLaptop = ${lib.boolToString host.isLaptop}, which does not match services.power-profiles-daemon.enable.";
              }
              {
                assertion = host.hasNvidia == (lib.elem "nvidia" osConfig.services.xserver.videoDrivers);
                message = "Host '${host.name}' has hasNvidia = ${lib.boolToString host.hasNvidia}, which does not match services.xserver.videoDrivers.";
              }
              {
                assertion = host.isPrimeOffload == (osConfig.hardware.nvidia.prime.offload.enable or false);
                message = "Host '${host.name}' has isPrimeOffload = ${lib.boolToString host.isPrimeOffload}, which does not match hardware.nvidia.prime.offload.enable.";
              }
            ];

          networking.hostName = lib.mkDefault (Host.effectiveName host);
          time.timeZone = lib.mkDefault (Host.effectiveTimeZone flakeConfig.identity host);
          # Allow declarative files to replace stale unmanaged files.
          hjem.clobberByDefault = true;
        };
    };

  # Inject hjem-rum, nix-splice, and typed host facts directly into the user
  # (`hjem`) scope so both NixOS and standalone `hjem-relink` evaluate the exact
  # same module set without depending on `osConfig`.
  # type: userHjemDefaults :: HostAspectFn
  userHjemDefaults =
    { host, ... }:
    {
      hjem = {
        imports = [
          inputs.hjem-rum.hjemModules.default
          inputs.nix-splice.hjemModules.default
        ];

        splice = {
          prefix = lib.mkDefault "nixos";
          vars = {
            hostName = lib.mkDefault (Host.effectiveName host);
            timeZone = lib.mkDefault (Host.effectiveTimeZone flakeConfig.identity host);
            compositor = lib.mkDefault host.compositor;
            isVm = lib.mkDefault host.isVm;
            isLaptop = lib.mkDefault host.isLaptop;
            hasNvidia = lib.mkDefault host.hasNvidia;
            isPrimeOffload = lib.mkDefault host.isPrimeOffload;
            keyboard = lib.mkDefault host.keyboard;
            displays = lib.mkDefault host.displays;
          };
        };
      };
    };

  # Forward the host's selected compositor aspect into the user (hjem) scope.
  # Required because den.batteries.host-aspects only walks den.aspects.<host>,
  # not den.schema.host.includes (hostDefaults).
  # type: userCompositor :: HostAspectFn
  userCompositor =
    { host, ... }:
    {
      includes = Host.compositorAspects den.aspects host;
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
    userHjemDefaults
  ];

  # Hosts accept typed metadata and receive user-provided NixOS configs.
  den.schema.host.imports = [ hostFields ];
  den.schema.host.includes = [
    den.batteries.mutual-provider
    hostDefaults
  ];

  flake.lib = {
    inherit Display Host;
  };

  # Expose hostname aliases (e.g. `kolbo` -> `laptop-nvidia`, `bropor` -> `desktop`)
  # so bare `nh os switch` and `nixos-rebuild switch --flake .` resolve the current machine.
  flake.nixosConfigurations = lib.concatMapAttrs (
    _arch: hosts:
    lib.concatMapAttrs (
      name: host:
      lib.optionalAttrs (Host.hasAlias name host) {
        ${host.hostName} = config.flake.nixosConfigurations.${name};
      }
    ) hosts
  ) config.den.hosts;
}
