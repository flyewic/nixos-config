{ config, den, ... }:
let
  user = config.identity.username;
in
{
  den.hosts.x86_64-linux.laptop-nvidia = {
    hostName = "kolbo";
    timeZone = "Europe/Stockholm";
    compositor = "umbriel";
    keyboard = {
      layout = "se";
      variant = "nodeadkeys";
    };
    users.${user} = { };
  };

  den.aspects.laptop-nvidia = {
    includes = with den.aspects; [
      limine-secure-boot
      tpm2
      disko
      preset-laptop
      nvidia-prime
    ];

    hjem.splice.vars.umbrielMonitors = ''
      [output.eDP-2]
      mode = "3072x1920@165.002"
      position = [0, 0]
      scale = 1.5
      vrr = "always"
    '';

    nixos = {
      imports = [
        ./_disk.nix
        ./_hardware.nix
      ];

      # lspci on this machine, then convert hex to decimal.
      # NVIDIA AD107M at 01:00.0 -> PCI:1@0:0:0.
      # Intel Iris Xe at 00:02.0 -> PCI:0@0:2:0. Leave amdgpuBusId empty.
      hardware.nvidia.prime.nvidiaBusId = "PCI:1@0:0:0";
      hardware.nvidia.prime.intelBusId = "PCI:0@0:2:0";
      hardware.nvidia.prime.amdgpuBusId = "";

      # Readable boot menu on the 3072x1920 panel.
      boot.loader.limine.style.graphicalTerminal.font.scale = "2x2";
    };
  };
}
