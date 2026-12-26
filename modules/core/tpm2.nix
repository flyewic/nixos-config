{ ... }:
{
  # TPM2 support and automatic LUKS2 unlock in systemd initrd.
  #
  # Pair with `limine-secure-boot`, then enroll once Secure Boot is enabled:
  #   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/disk-main-root
  # Keep a passphrase (or `--recovery-key`) in another LUKS slot as fallback.
  # type: nixos :: NixosModule
  den.aspects.tpm2.nixos =
    { lib, pkgs, ... }:
    {
      options.boot.initrd.luks.devices = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            crypttabExtraOpts = [ "tpm2-device=auto" ];
          }
        );
      };

      config = {
        security.tpm2.enable = true;
        boot.initrd.systemd.tpm2.enable = true;
        environment.systemPackages = [ pkgs.tpm2-tools ];
      };
    };
}
