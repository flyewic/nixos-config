{
  config,
  den,
  lib,
  ...
}:
let
  user = config.identity.username;
  hostData = (builtins.fromJSON (builtins.readFile ../../../config/generated/hosts.json)).vm;
  extras = (builtins.fromJSON (builtins.readFile ../../../config/generated/host-extras.json)).vm;
in
{
  den.hosts.x86_64-linux.vm = hostData // {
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
      security.sudo-rs.wheelNeedsPassword = lib.mkForce false;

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
        lib.mkIf (comp != null) {
          command = sessionCmds.${comp};
          inherit user;
        };

      # QEMU/KVM with virgl GL acceleration.
      virtualisation.vmVariant.virtualisation = extras.vmVariant // {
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

    hjem.chord.modKey = "alt";
  };
}
