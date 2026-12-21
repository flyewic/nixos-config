{
  config,
  den,
  lib,
  ...
}:
let
  user = config.identity.username;
in
{
  den.hosts.x86_64-linux.vm = {
    hostName = "nixos-vm";
    compositor = "umbriel";
    # The host compositor owns Super, so the VM uses Alt as Mod.
    # Disable the hardware cursor plane to avoid QEMU virgl's flipped/double cursor.
    umbriel = {
      modKey = "Alt";
      hardwareCursor = false;
    };
    niri = {
      modKey = "Alt";
      disableCursorPlane = true;
    };
    # Kept for quick swapping back to Hyprland in the VM.
    hyprland = {
      mod = "ALT";
      monitor = ''
        hl.monitor({
            output = "",
            mode = "1920x1080@60",
            position = "auto",
            scale = 1,
        })
      '';
    };
    users.${user} = { };
  };

  den.aspects.vm = {
    includes = [ den.aspects.preset-vm ];

    nixos = {
      imports = [
        ./_hardware.nix
        ./_qemu.nix
      ];

      # Match the VM's Alt Mod key across all chord-managed compositors.
      chord.modKey = "alt";

      # Known VM passwords; wheel sudo stays passwordless.
      users.users.${user}.initialPassword = "nixos";
      users.users.root.initialPassword = "nixos";
      security.sudo.wheelNeedsPassword = lib.mkForce false;

      # Autologin straight into the selected compositor on first boot in the VM;
      # logging out drops back to noctalia-greeter.
      services.greetd.settings.initial_session =
        let
          sessionCmds = {
            umbriel = "start-umbriel";
            niri = "niri-session";
            hyprland = "start-hyprland";
            river = "river";
          };
          comp = config.den.hosts.x86_64-linux.vm.compositor;
        in
        {
          command = sessionCmds.${comp};
          inherit user;
        };

      # Disable wlroots hardware cursors for noctalia-greeter under QEMU virgl.
      environment.sessionVariables.WLR_NO_HARDWARE_CURSORS = "1";
      systemd.services.greetd.environment.WLR_NO_HARDWARE_CURSORS = "1";

      # QEMU/KVM with virgl GL acceleration.
      virtualisation.vmVariant.virtualisation = {
        memorySize = 8192;
        cores = 8;
        diskSize = 8192;
        graphics = true;
        qemu.options = [
          "-vga"
          "none"
          "-device"
          "virtio-vga-gl"
          "-display"
          "sdl,gl=on"
        ];
      };
    };
  };
}
