# Personal identity and defaults. Forking this repo? Edit this file and
# modules/hosts/* — everything in modules/aspects/ and modules/presets/
# stays generic.
{ config, lib, ... }:
{
  options.identity = {
    username = lib.mkOption {
      type = lib.types.str;
      default = "flye";
      description = "Primary normal user account across hosts.";
    };

    stateVersion = lib.mkOption {
      type = lib.types.str;
      default = "26.05";
      description = "Default NixOS stateVersion. Hosts installed later override this.";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = "Europe/Stockholm";
      description = "Default timezone when a host does not set its own.";
    };

    git = {
      name = lib.mkOption {
        type = lib.types.str;
        default = "flyewic";
      };

      email = lib.mkOption {
        type = lib.types.str;
        default = "22092995+flyewic@users.noreply.github.com";
      };
    };

    keyboard = {
      layout = lib.mkOption {
        type = lib.types.str;
        default = "us";
      };

      variant = lib.mkOption {
        type = lib.types.str;
        default = "";
      };
    };

    adminAuthorizedKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "ssh-ed25519 AAAA... admin@bropor" ];
      description = ''
        SSH public keys allowed to log in as root and as the primary user.
        Used by `nh os switch --target-host` and `nixos-anywhere`.
      '';
    };
  };

  config = {
    identity = {
      username = "flye";
      stateVersion = "26.05";
      timeZone = "Europe/Stockholm";
      git = {
        name = "flyewic";
        email = "22092995+flyewic@users.noreply.github.com";
      };
      keyboard = {
        layout = "us";
        variant = "";
      };
      adminAuthorizedKeys = [ ];
    };

    # Primary user aspect. Host-projected aspects supply most hjem config;
    # user-only tweaks can be added here.
    den.aspects.${config.identity.username} = { };
  };
}
