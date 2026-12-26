{ config, den, ... }:
let
  user = config.identity.username;
  hostData =
    (builtins.fromJSON (builtins.readFile ../../../config/generated/hosts.json))."laptop-nvidia";
  extras =
    (builtins.fromJSON (builtins.readFile ../../../config/generated/host-extras.json))."laptop-nvidia";
in
{
  den.hosts.x86_64-linux.laptop-nvidia = hostData // {
    users.${user} = { };
  };

  den.aspects.laptop-nvidia = {
    includes = with den.aspects; [
      limine-secure-boot
      tpm2
      disko
      preset-laptop
      nvidia-prime
      rigg
    ];

    nixos = {
      imports = [
        ./_disk.nix
        ./_hardware.nix
        ./_audio.nix
      ];

      hardware.nvidia.prime = extras.prime;
      boot.loader.limine.style.graphicalTerminal.font.scale = extras.limineFontScale;
      services.powerProfileSync.lowBatteryKanshiProfile = extras.lowBatteryKanshiProfile;
      programs.rigg = extras.rigg;
    };

    hjem.xdg.config.files."kanshi/config".text = extras.kanshiConfig;
  };
}
