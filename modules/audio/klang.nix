{ lib, self, ... }:
{
  den.aspects.klang = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      let
        klang = self.packages.${pkgs.stdenv.hostPlatform.system}.klang;
      in
      {
        environment.systemPackages = [ klang ];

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

    # Ship the Noctalia v5 Luau plugin and enable it via kroma's merged config.
    # type: hjem :: HjemModule
    hjem =
      { options, pkgs, ... }:
      {
        config = {
          xdg.data.files = {
            "noctalia/plugins/klang/plugin.toml".source = ./klang/noctalia-plugin/plugin.toml;
            "noctalia/plugins/klang/widget.luau".source = ./klang/noctalia-plugin/widget.luau;
            "noctalia/plugins/klang/panel.luau".source = ./klang/noctalia-plugin/panel.luau;
          };
        }
        // lib.optionalAttrs (options ? kroma) {
          kroma.targets.noctalia.extraConfig = {
            plugins.enabled = [ "klang/klang" ];
            plugin_settings."klang/klang" = {
              panel_open_near_click = true;
              panel_placement = "attached";
            };
          };
        }
        // lib.optionalAttrs (options ? agents) {
          agents.skillPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.klang ];
        };
      };
  };
}
