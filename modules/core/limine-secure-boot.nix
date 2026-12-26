{ ... }:
{
  # UEFI bootloader with Limine + Secure Boot (sbctl).
  #
  # Replaces `den.aspects.boot` (systemd-boot). On first switch, Limine
  # auto-generates signing keys in `/var/lib/sbctl` and signs its EFI binary
  # with the enrolled `limine.conf` hash.
  #
  # One-time enrollment per host:
  # 1. Switch to a generation with this aspect enabled (generates keys and signs
  #    `/boot/efi/limine/BOOTX64.EFI`).
  # 2. Reboot into UEFI firmware and reset Secure Boot to Setup Mode.
  # 3. Boot NixOS via Limine and run:
  #      sudo sbctl enroll-keys --microsoft --firmware-builtin
  # 4. Reboot into UEFI firmware and enable Secure Boot.
  # type: nixos :: NixosModule
  den.aspects.limine-secure-boot.nixos =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:
    let
      limineFont =
        pkgs.runCommand "jetbrains-mono-limine-8x16.bin"
          {
            nativeBuildInputs = [ (pkgs.python3.withPackages (ps: [ ps.pillow ])) ];
          }
          ''
            python3 ${./limine/mk-limine-font.py} \
              ${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMono-Medium.ttf \
              $out
          '';
    in
    {
      config = {
        boot.loader = {
          systemd-boot.enable = lib.mkForce false;
          efi.canTouchEfiVariables = lib.mkDefault true;
          limine = {
            enable = true;
            # ~60M per generation; keep a 512M-1G ESP from filling.
            maxGenerations = lib.mkDefault 5;
            secureBoot = {
              enable = true;
              autoGenerateKeys = true;
            };
            additionalFiles."limine/jetbrains-mono-8x16.bin" = limineFont;
            extraConfig = ''
              term_font: boot():/limine/jetbrains-mono-8x16.bin
              term_font_size: 8x16
            '';
            style = {
              wallpapers = lib.mkDefault [ ./limine/wallpaper.jpg ];
              wallpaperStyle = lib.mkDefault "stretched";
              interface = {
                branding = lib.mkDefault "${config.networking.hostName} :: NixOS ${config.system.nixos.release} (linux ${config.boot.kernelPackages.kernel.version})";
                helpHidden = lib.mkDefault true;
              };
              graphicalTerminal = {
                margin = lib.mkDefault 96;
                marginGradient = lib.mkDefault 20;
                font.spacing = lib.mkDefault 1;
              };
            };
          };
        };

        environment.systemPackages = [
          pkgs.efibootmgr
          pkgs.sbctl
        ];

        # Limine does not read systemd-boot's random-seed; leaving this enabled
        # touches /boot during early boot and stalls sysinit.target.
        systemd.services.systemd-boot-random-seed.enable = false;
      }
      // lib.optionalAttrs (options ? kroma) {
        kroma.targets.limine.transparency = lib.mkDefault "40";
      };
    };
}
