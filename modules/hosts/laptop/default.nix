{ config, den, ... }:
let
  user = config.identity.username;
in
{
  den.hosts.x86_64-linux.laptop = {
    hostName = "TODO_LAPTOP_HOSTNAME";
    compositor = "umbriel";
    keyboard = {
      layout = "se";
      variant = "nodeadkeys";
    };
    users.${user} = { };
  };

  den.aspects.laptop = {
    includes = with den.aspects; [
      disko
      preset-laptop
    ];

    nixos.imports = [
      ./_disk.nix
      ./_hardware.nix
    ];
  };
}
