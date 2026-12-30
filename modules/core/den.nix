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
          type = lib.types.addCheck lib.types.number (n: n > 0);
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
          type = lib.types.addCheck lib.types.number (n: n > 0);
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
      mode = d: "${toString d.width}x${toString d.height}@${builtins.toJSON d.refresh}";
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
        type = lib.types.nullOr (
          lib.types.enum [
            "umbriel"
            "niri"
            "hyprland"
            "river"
          ]
        );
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
              {
                assertion = builtins.length (lib.filter (d: d.primary) (lib.attrValues host.displays)) <= 1;
                message = "Host '${host.name}' marks more than one display as primary.";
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
  options.flake.lib = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    default = { };
    description = "Shared pure Nix helper functions exposed on flake.lib.";
  };

  config = {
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

    configTests.core-den =
      { ... }:
      let
        sampleDisplay = {
          primary = true;
          width = 3072;
          height = 1920;
          refresh = 165.002;
          position = [
            1920
            0
          ];
          scale = 1.5;
          vrr = "always";
          hdr = false;
        };
        secondaryDisplay = sampleDisplay // {
          primary = false;
          width = 1920;
          height = 1080;
          refresh = 60.0;
          position = [
            0
            0
          ];
        };
        sampleHost = {
          name = "laptop-nvidia";
          hostName = "kolbo";
          timeZone = null;
          compositor = "umbriel";
          isVm = false;
          isLaptop = true;
          hasNvidia = true;
          isPrimeOffload = true;
          displays = { };
          keyboard = config.identity.keyboard;
          users = { };
        };
      in
      {
        displayFormatting = {
          expr = {
            mode = Display.mode sampleDisplay;
            x = Display.x sampleDisplay;
            y = Display.y sampleDisplay;
            pos = Display.pos "," sampleDisplay;
            refreshInt = Display.refreshInt sampleDisplay;
          };
          expected = {
            mode = "3072x1920@165.002";
            x = 1920;
            y = 0;
            pos = "1920,0";
            refreshInt = 165;
          };
        };

        displayPrimarySelection = {
          expr = {
            withPrimary = Display.primary {
              a = secondaryDisplay;
              b = sampleDisplay;
            };
            fallbackFirst = Display.primary { a = secondaryDisplay; };
            empty = Display.primary { };
          };
          expected = {
            withPrimary = sampleDisplay;
            fallbackFirst = secondaryDisplay;
            empty = null;
          };
        };

        hostHelpers = {
          expr = {
            hasAlias = Host.hasAlias "laptop-nvidia" sampleHost;
            sameNameNotAlias = Host.hasAlias "kolbo" sampleHost;
            todoNotAlias = Host.hasAlias "laptop" (sampleHost // { hostName = "TODO-laptop"; });
            effectiveName = Host.effectiveName sampleHost;
            effectiveNameFallback = Host.effectiveName (sampleHost // { hostName = null; });
            effectiveTimeZone = Host.effectiveTimeZone config.identity sampleHost;
            compositorAspects = Host.compositorAspects { umbriel = "ok"; } sampleHost;
            missingCompositor = Host.compositorAspects { } sampleHost;
          };
          expected = {
            hasAlias = true;
            sameNameNotAlias = false;
            todoNotAlias = false;
            effectiveName = "kolbo";
            effectiveNameFallback = "laptop-nvidia";
            effectiveTimeZone = config.identity.timeZone;
            compositorAspects = [ "ok" ];
            missingCompositor = [ ];
          };
        };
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
  };
}
