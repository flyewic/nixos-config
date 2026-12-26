{ config, den, ... }:
let
  user = config.identity.username;
in
{
  den.hosts.x86_64-linux.laptop = {
    hostName = "TODO_LAPTOP_HOSTNAME";
    compositor = "umbriel";
    isLaptop = true;
    keyboard = {
      layout = "se";
      variant = "nodeadkeys";
    };
    users.${user} = { };
  };

  den.aspects.laptop = {
    includes = with den.aspects; [
      limine-secure-boot
      tpm2
      disko
      preset-laptop
    ];

    nixos.imports = [
      ./_disk.nix
      ./_hardware.nix
    ];
  };
}
