{ config, ... }:
{
  den.aspects.nh.nixos = {
    programs.nh = {
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--keep-since 14d --keep 2";
      flake = "/home/${config.identity.username}/nixos-config";
    };
  };
}
