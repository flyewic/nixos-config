{
  den.aspects.udev.nixos = {
    # Vial QMK keyboard WebHID / WebUSB access for active local sessions.
    services.udev.extraRules = ''
      KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{serial}=="*vial:f64c2b3c*", MODE="0660", TAG+="uaccess"
      SUBSYSTEM=="usb", ATTRS{serial}=="*vial:f64c2b3c*", MODE="0660", TAG+="uaccess"
    '';
  };
}
