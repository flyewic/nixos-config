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

  # Shared host behavior driven by typed host metadata.
  hostDefaults =
    { host, ... }:
    {
      includes = lib.optional (host.compositor != null) den.aspects.${host.compositor};

      nixos = {
        networking.hostName = lib.mkDefault (if host.hostName != null then host.hostName else host.name);
        time.timeZone = lib.mkDefault (
          if host.timeZone != null then host.timeZone else config.identity.timeZone
        );
        # Inject hjem-rum and nix-splice modules into every host's hjem evaluation
        # and allow declarative files to replace stale unmanaged files.
        hjem = {
          clobberByDefault = true;
          extraModules = [
            inputs.hjem-rum.hjemModules.default
            inputs.nix-splice.hjemModules.default
          ];
        };
      };
    };

  # Forward the host's selected compositor aspect and shared nix-splice vars
  # into the user (hjem) scope.
  userCompositor =
    { host, user, ... }:
    {
      includes = lib.optional (host.compositor != null) den.aspects.${host.compositor};

      hjem.splice = {
        prefix = lib.mkDefault "nixos";
        vars = {
          keyboard = host.keyboard;
          umbriel = host.umbriel;
          niri = host.niri;
          hyprland = host.hyprland;
        };
      };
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
}
