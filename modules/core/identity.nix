# Personal identity and defaults. Forking this repo? Edit `config/identity.ts`
# and `config/hosts/*.ts` (then run `malm run gen-config`): everything under
# `modules/` stays generic.
{
  config,
  lib,
  ...
}:
let
  identityData = builtins.fromJSON (builtins.readFile ../../config/generated/identity.json);
in
{
  options.identity = {
    username = lib.mkOption {
      type = lib.types.str;
      default = identityData.username;
      description = "Primary normal user account across hosts.";
    };

    stateVersion = lib.mkOption {
      type = lib.types.str;
      default = identityData.stateVersion;
      description = "Default NixOS stateVersion. Hosts installed later override this.";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = identityData.timeZone;
      description = "Default timezone when a host does not set its own.";
    };

    git = {
      name = lib.mkOption {
        type = lib.types.str;
        default = identityData.git.name;
      };

      email = lib.mkOption {
        type = lib.types.str;
        default = identityData.git.email;
      };
    };

    keyboard = {
      layout = lib.mkOption {
        type = lib.types.str;
        default = identityData.keyboard.layout;
      };

      variant = lib.mkOption {
        type = lib.types.str;
        default = identityData.keyboard.variant;
      };
    };

    adminAuthorizedKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = identityData.adminAuthorizedKeys;
      example = [ "ssh-ed25519 AAAA... admin@bropor" ];
      description = ''
        SSH public keys allowed to log in as root and as the primary user.
        Used by `nh os switch --target-host` and `nixos-anywhere`.
      '';
    };
  };

  config = {
    identity = identityData;

    # Primary user aspect. Host-projected aspects supply most hjem config;
    # user-only tweaks can be added here.
    den.aspects.${config.identity.username} = { };
  };
}
