{ ... }:
{
  den.aspects.printing.nixos = {
    # Driverless IPP Everywhere / AirPrint via CUPS + Avahi dnssd discovery.
    services.printing.enable = true;
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
  };
}
