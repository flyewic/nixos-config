{
  # TODO: replace with `malm run facter desktop` and `hardware.facter.reportPath = ./_facter.json;`.
  # virtio modules let the same file boot a QEMU VM before the generated file exists.
  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
    "virtio_pci"
    "virtio_blk"
    "virtio_scsi"
  ];
  hardware.enableRedistributableFirmware = true;
}
