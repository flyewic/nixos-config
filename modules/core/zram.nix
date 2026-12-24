{ ... }:
{
  # One zstd device, half of RAM, priority 5. That priority sits above the
  # disk swapfiles, so pressure hits zram first. The swapfile stays the
  # hibernation image: a zram device is gone after power off.
  den.aspects.zram.nixos = {
    zramSwap.enable = true;

    # Tune VM subsystem for zram and prevent RAM spikes from freezing the UI.
    boot.kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
    };

    systemd.oomd = {
      enableRootSlice = true;
      enableUserSlices = true;
    };
  };
}
