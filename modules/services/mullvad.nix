{ lib, ... }:
{
  den.aspects.mullvad = {
    nixos = {
      services.mullvad-vpn = {
        enable = true;
        gui.enable = true;
      };
    };

    # Ship the Noctalia v5 Luau plugin and enable it via kroma's merged config.
    # type: hjem :: HjemModule
    hjem =
      { options, ... }:
      {
        config = {
          xdg.data.files = {
            "noctalia/plugins/mullvad/plugin.toml".source = ./mullvad/noctalia-plugin/plugin.toml;
            "noctalia/plugins/mullvad/widget.luau".source = ./mullvad/noctalia-plugin/widget.luau;
            "noctalia/plugins/mullvad/panel.luau".source = ./mullvad/noctalia-plugin/panel.luau;
          };
        }
        // lib.optionalAttrs (options ? kroma) {
          kroma.targets.noctalia.extraConfig = {
            plugins.enabled = [ "mullvad/mullvad" ];
            plugin_settings."mullvad/mullvad" = {
              panel_open_near_click = true;
              panel_placement = "attached";
            };
          };
        };
      };
  };
}
