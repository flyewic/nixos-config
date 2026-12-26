{ ... }:
{
  # Shared UEFI bootloader defaults for bare-metal hosts (not `vm`, which uses
  # direct kernel boot). Hosts using Limine + Secure Boot include
  # `den.aspects.limine-secure-boot` instead.
  # type: nixos :: NixosModule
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
