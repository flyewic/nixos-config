# Lenovo Yoga Pro 9 14IRP8 (83BU) subwoofer fix.
#
# The 14IRP8 pairs a Realtek ALC287 codec (tweeters, SSID 17aa:38bf) with
# Texas Instruments TAS2781 smart amplifiers (subwoofers, i2c-TIAS2781:00 on
# Intel DesignWare I2C controller 0000:00:10.0). Mainline Linux already ships
# the ALC287_FIXUP_TAS2781_I2C quirk and TAS2XXX38BF.bin firmware, but runtime
# power management and idle suspension cut power to the I2C bus (D3cold) and
# wipe the TAS2781 DSP register state; on resume the driver skips reloading the
# program unless "Speaker Force Firmware Load" is enabled.
{ pkgs, ... }:
let
  forceFwLoad = pkgs.writeShellScript "tas2781-force-fwload" ''
    set -eu
    amixer="${pkgs.alsa-utils}/bin/amixer"
    for _ in $(seq 1 20); do
      if "$amixer" -c sofhdadsp cset "iface=CARD,name=Speaker Force Firmware Load" on >/dev/null 2>&1; then
        exit 0
      fi
      sleep 0.5
    done
    echo "tas2781-force-fwload: Speaker Force Firmware Load control not found on sofhdadsp" >&2
    exit 1
  '';
in
{
  # Keep the HDA controller out of aggressive power-save states.
  boot.extraModprobeConfig = ''
    options snd-hda-intel power_save=0 power_save_controller=N
  '';

  # Keep the parent DesignWare I2C controller (0000:00:10.0) and the TAS2781
  # amplifier device powered on so D3cold does not erase amp DSP registers.
  # ACTION=="bind" is needed because i2c_designware resets power/control to auto.
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="pci", KERNEL=="0000:00:10.0", ATTR{power/control}="on"
    ACTION=="add|bind", SUBSYSTEM=="i2c", KERNEL=="i2c-TIAS2781:*", ATTR{power/control}="on"
  '';

  # Stop WirePlumber from suspending the internal speaker node on idle, which
  # otherwise closes the HDA stream and triggers TAS2781 runtime autosuspend.
  services.pipewire.wireplumber.extraConfig."99-yoga-pro-9-no-suspend" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          { "node.name" = "~alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.*"; }
        ];
        actions.update-props = {
          "session.suspend-timeout-seconds" = 0;
          "node.pause-on-idle" = false;
          "node.suspend-on-idle" = false;
        };
      }
    ];
  };

  # Enable "Speaker Force Firmware Load" on boot and after sleep/resume so the
  # TAS2781 driver reloads TAS2XXX38BF.bin if the amps were power-cycled.
  systemd.services.tas2781-force-fwload = {
    description = "Enable TAS2781 forced DSP firmware reload for Yoga Pro 9 subwoofers";
    after = [
      "sound.target"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    wantedBy = [
      "sound.target"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = forceFwLoad;
    };
  };
}
