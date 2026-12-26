{ config, den, ... }:
let
  user = config.identity.username;
  hostData = (builtins.fromJSON (builtins.readFile ../../../config/generated/hosts.json)).laptop;
in
{
  den.hosts.x86_64-linux.laptop = hostData // {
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
