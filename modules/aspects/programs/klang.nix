{ self, ... }:
{
  den.aspects.klang = {
    nixos =
      { pkgs, ... }:
      let
        klang = self.packages.${pkgs.stdenv.hostPlatform.system}.klang;
      in
      {
        environment.systemPackages = [ klang ];

        # Ensure Noctalia's user service can execute `klang` and `klang-gui`.
        systemd.user.services.noctalia.path = [ klang ];

        systemd.user.services.klangd = {
          description = "Klang PipeWire audio routing and real-time DSP daemon";
          after = [
            "pipewire.service"
            "wireplumber.service"
          ];
          wants = [ "pipewire.service" ];
          bindsTo = [ "pipewire.service" ];
          partOf = [ "pipewire.service" ];
          wantedBy = [ "default.target" ];
          environment.RUST_LOG = "info";
          serviceConfig = {
            Type = "simple";
            ExecStart = "${klang}/bin/klangd";
            Restart = "on-failure";
            RestartSec = 2;
            SuccessExitStatus = 75;
            RestartForceExitStatus = 75;
            RestartMode = "direct";
          };
        };
      };

    # Ship the Noctalia v5 Luau plugin, auto-enable it, and place its bar widget
    # next to volume on the top bar.
    hjem =
      { pkgs, ... }:
      let
        klang = self.packages.${pkgs.stdenv.hostPlatform.system}.klang;
        toml = pkgs.formats.toml { };
      in
      {
        agents.skills.klang = "${klang}/share/klang/skills/klang";

        xdg.data.files = {
          "noctalia/plugins/klang/plugin.toml".source = ./klang/noctalia-plugin/plugin.toml;
          "noctalia/plugins/klang/widget.luau".source = ./klang/noctalia-plugin/widget.luau;
          "noctalia/plugins/klang/panel.luau".source = ./klang/noctalia-plugin/panel.luau;
        };

        xdg.config.files."noctalia/klang.toml".source = toml.generate "noctalia-klang.toml" {
          plugins.enabled = [ "klang/klang" ];
          bar.default.end = [
            "media"
            "tray"
            "notifications"
            "clipboard"
            "network"
            "bluetooth"
            "klang/klang:bar"
            "volume"
            "brightness"
            "battery"
            "control-center"
            "session"
          ];
        };
      };
  };
}
