{ config, lib, ... }:
let
  user = config.identity.username;
  keys = config.identity.adminAuthorizedKeys;
in
{
  den.aspects.users.nixos = {
    users.users.${user} = {
      isNormalUser = true;
      extraGroups = [
        "wheel"
        "networkmanager"
        "dialout"
      ];
      openssh.authorizedKeys.keys = keys;
    };

    users.users.root.openssh.authorizedKeys.keys = keys;
    security.sudo-rs = {
      enable = true;
      wheelNeedsPassword = lib.mkDefault true;
      extraConfig = ''
        Defaults pwfeedback
      '';
    };
  };
}
