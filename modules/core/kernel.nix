{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.kernel.nixos =
    { lib, pkgs, ... }:
    {
      # The default kernel on this nixos-unstable pin is the 6.18 LTS.
      # linuxPackages_latest is the current mainline in the same pin.
      boot.kernelPackages = pkgs.linuxPackages_latest;

      # Short bootloader menu wait (systemd initrd is already default on this pin).
      boot.loader.timeout = lib.mkDefault 1;

      # TCP BBR + FQ queueing for lower latency under load, plus higher mmap
      # and inotify limits for Steam/Proton and large dev workspaces.
      boot.kernelModules = [ "tcp_bbr" ];
      boot.kernel.sysctl = {
        "net.core.default_qdisc" = "fq";
        "net.ipv4.tcp_congestion_control" = "bbr";
        "vm.max_map_count" = 2147483642;
        "fs.inotify.max_user_watches" = 524288;
        "fs.inotify.max_user_instances" = 1024;
      };
    };
}
