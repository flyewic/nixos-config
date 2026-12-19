{ config, den, ... }:
let
  user = config.identity.username;
in
{
  den.hosts.x86_64-linux.desktop = {
    hostName = "bropor";
    timeZone = "Europe/Stockholm";
    compositor = "umbriel";
    users.${user} = { };
  };

  den.aspects.desktop = {
    includes = with den.aspects; [
      disko
      preset-workstation
    ];

    nixos.imports = [
      ./_disk.nix
      ./_hardware.nix
    ];
  };
}
