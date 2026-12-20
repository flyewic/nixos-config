{ ... }:
{
  # Shared UEFI bootloader defaults for bare-metal hosts (not `vm`, which uses
  # direct kernel boot).
  #
  # To try Limine + Secure Boot on a host:
  # 1. Run `sbctl create-keys`, reboot into BIOS Setup Mode, and run
  #    `sbctl enroll-keys -m -f`.
  # 2. Override on that host:
  #      boot.loader.systemd-boot.enable = lib.mkForce false;
  #      boot.loader.limine = {
  #        enable = true;
  #        secureBoot.enable = true;
  #      };
  den.aspects.boot.nixos =
    { lib, ... }:
    {
      boot.loader = {
        systemd-boot = {
          enable = lib.mkDefault true;
          # ~60M per generation; keep a 1G ESP from filling.
          configurationLimit = lib.mkDefault 5;
        };
        efi.canTouchEfiVariables = lib.mkDefault true;
      };
    };
}
