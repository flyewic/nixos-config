{ lib, ... }:
{
  den.aspects.network.nixos = {
    networking.networkmanager = {
      enable = true;
      wifi.backend = "iwd";
    };
    # Single atomic nftables load instead of ~60 sequential iptables invocations.
    networking.nftables.enable = true;
    # Start nftables right after kernel modules load (matching legacy
    # firewall.service) so it overlaps with local-fs/sysinit instead of
    # stalling NetworkManager sequentially after sysinit.target.
    systemd.services.nftables = {
      after = lib.mkForce [ "systemd-modules-load.service" ];
      wants = lib.mkForce [ "network-pre.target" ];
    };
    # Don't stall boot waiting for an online network interface.
    systemd.services.NetworkManager-wait-online.enable = false;
  };
}
