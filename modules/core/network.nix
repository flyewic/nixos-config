{ ... }:
{
  den.aspects.network.nixos = {
    networking.networkmanager.enable = true;
    # Don't stall boot waiting for an online network interface.
    systemd.services.NetworkManager-wait-online.enable = false;
  };
}
