# Lenovo Yoga Pro 9 14IRP8 (83BU) subwoofer fix.
#
# The 14IRP8 pairs a Realtek ALC287 codec (tweeters, SSID 17aa:38bf) with
# Texas Instruments TAS2781 smart amplifiers (subwoofers, i2c-TIAS2781:00 on
# Intel DesignWare I2C controller 0000:00:10.0). Mainline Linux already ships
# the ALC287_FIXUP_TAS2781_I2C quirk and TAS2XXX38BF.bin firmware, but D3cold
# on the I2C controller wipes amp DSP registers and runtime resume skips
# reloading the program unless "Speaker Force Firmware Load" is enabled.
#
# Keeping only the I2C controller awake and enabling forced firmware reload
# lets the Intel SOF DSP and WirePlumber suspend normally on idle to save
# battery, while still waking the subwoofers when playback starts.
{ pkgs, ... }:
let
  forceFwLoad = pkgs.writeShellScript "tas2781-force-fwload" ''
    set -eu
    amixer="${pkgs.alsa-utils}/bin/amixer"
    for _ in $(seq 1 50); do
      if "$amixer" -c sofhdadsp cset "iface=CARD,name=Speaker Force Firmware Load" on >/dev/null 2>&1; then
        exit 0
      fi
      sleep 0.1
    done
    echo "tas2781-force-fwload: Speaker Force Firmware Load control not found on sofhdadsp" >&2
    exit 1
  '';
in
{
  # Keep the parent DesignWare I2C controller (0000:00:10.0) and the TAS2781
  # amplifier device powered on so D3cold does not erase amp DSP registers.
  # ACTION=="bind" is needed because i2c_designware resets power/control to auto.
  # Trigger tas2781-force-fwload once sofhdadsp actually appears instead of
  # polling from sound.target during early boot.
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="pci", KERNEL=="0000:00:10.0", ATTR{power/control}="on"
    ACTION=="add|bind", SUBSYSTEM=="i2c", KERNEL=="i2c-TIAS2781:*", ATTR{power/control}="on"
    ACTION=="add|change", SUBSYSTEM=="sound", KERNEL=="card*", ATTR{id}=="sofhdadsp", TAG+="systemd", ENV{SYSTEMD_WANTS}+="tas2781-force-fwload.service"
  '';

  # Enable "Speaker Force Firmware Load" when sofhdadsp appears and after
  # sleep/resume so the TAS2781 driver reloads TAS2XXX38BF.bin on playback.
  systemd.services.tas2781-force-fwload = {
    description = "Enable TAS2781 forced DSP firmware reload for Yoga Pro 9 subwoofers";
    after = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    wantedBy = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    serviceConfig = {
      Type = "simple";
      ExecStart = forceFwLoad;
    };
  };
}
