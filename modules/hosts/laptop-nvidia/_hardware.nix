{
  # From nixos-generate-config on kolbo. disko owns fileSystems and swap; den.aspects.boot owns the loader.
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "thunderbolt"
    "nvme"
    "usb_storage"
    "sd_mod"
    "rtsx_pci_sdmmc"
  ];
  # Early KMS so the Intel iGPU initializes in parallel with TPM2 LUKS unlock.
  boot.initrd.kernelModules = [ "i915" ];
  boot.kernelModules = [ "kvm-intel" ];
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;
}
