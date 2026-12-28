{ lib, ... }:
{
  den.aspects.screen-recorder = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        programs.gpu-screen-recorder.enable = true;
        environment.systemPackages = [ pkgs.slurp ];
      };

    # Ship the Noctalia v5 Luau plugin and enable it via kroma's merged config.
    # type: hjem :: HjemModule
    hjem =
      { options, ... }:
      {
        config = {
          xdg.data.files = {
            "noctalia/plugins/screen-recorder/plugin.toml".source =
              ./screen-recorder/noctalia-plugin/plugin.toml;
            "noctalia/plugins/screen-recorder/service.luau".source =
              ./screen-recorder/noctalia-plugin/service.luau;
            "noctalia/plugins/screen-recorder/widget.luau".source =
              ./screen-recorder/noctalia-plugin/widget.luau;
            "noctalia/plugins/screen-recorder/panel.luau".source = ./screen-recorder/noctalia-plugin/panel.luau;
            "noctalia/plugins/screen-recorder/translations/en.json".source =
              ./screen-recorder/noctalia-plugin/translations/en.json;
          };
        }
        // lib.optionalAttrs (options ? kroma) {
          kroma.targets.noctalia.extraConfig = {
            plugins.enabled = [ "screen-recorder/screen-recorder" ];
            plugin_settings."screen-recorder/screen-recorder" = {
              panel_open_near_click = true;
              panel_placement = "attached";
            };
          };
        };
      };
  };
}
