{ lib, ... }:
let
  # type: renderOutput :: string -> HostDisplay -> string
  renderOutput =
    name: d:
    let
      pos = "${toString (builtins.elemAt d.position 0)},${toString (builtins.elemAt d.position 1)}";
      vrr =
        if d.vrr == null then
          ""
        else if d.vrr == "off" then
          " adaptive_sync off"
        else
          " adaptive_sync on";
    in
    "  output ${name} enable mode ${toString d.width}x${toString d.height}@${toString d.refresh}Hz position ${pos} scale ${toString d.scale}${vrr}";

  # type: renderDefaultProfile :: { _: HostDisplay } -> string
  renderDefaultProfile =
    displays:
    if displays == { } then
      ""
    else
      ''
        profile default {
        ${lib.concatStringsSep "\n" (lib.mapAttrsToList renderOutput displays)}
        }
      '';
in
{
  # Dynamic Wayland output profile daemon (works across Umbriel, Niri, Hyprland,
  # and River) paired with Noctalia's `emar10/kanshi-profile` plugin.
  den.aspects.kanshi = {
    nixos = {
      services.kanshi.enable = true;
      systemd.user.services.kanshi.unitConfig.ConditionPathExists = "%h/.config/kanshi/config";
    };

    # type: hjem :: HjemModule
    hjem =
      { config, options, ... }:
      let
        defaultConfig = renderDefaultProfile (config.splice.vars.displays or { });
      in
      {
        config = {
          xdg.config.files = lib.mkIf (defaultConfig != "") {
            "kanshi/config".text = lib.mkDefault defaultConfig;
          };

          xdg.data.files = {
            "noctalia/plugins/kanshi/plugin.toml".source = ./kanshi/noctalia-plugin/plugin.toml;
            "noctalia/plugins/kanshi/widget.luau".source = ./kanshi/noctalia-plugin/widget.luau;
            "noctalia/plugins/kanshi/panel.luau".source = ./kanshi/noctalia-plugin/panel.luau;
          };

          hjemRelink.hooks.kanshi = {
            patterns = [ "*/.config/kanshi/*" ];
            command = ''
              if command -v kanshictl >/dev/null 2>&1 && systemctl --user is-active --quiet kanshi.service 2>/dev/null; then
                if kanshictl reload; then
                  echo "hjem-relink: reloaded kanshi"
                else
                  echo "hjem-relink: failed to reload kanshi" >&2
                fi
              fi
            '';
          };
        }
        // lib.optionalAttrs (options ? kroma) {
          kroma.targets.noctalia.extraConfig = {
            plugins.enabled = [ "kanshi/kanshi" ];
            plugin_settings."kanshi/kanshi" = {
              panel_open_near_click = true;
              panel_placement = "attached";
            };
          };
        };
      };
  };
}
