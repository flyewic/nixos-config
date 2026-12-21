{ ... }:
let
  # Flatpak data dir. The filename stem is the preset name.
  data = ".var/app/com.github.wwmm.easyeffects/data/easyeffects";
in
{
  den.aspects.easyeffects = {
    nixos =
      { pkgs, ... }:
      let
        kwriteconfig6 = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6";
      in
      {
        services.flatpak.packages = [ "com.github.wwmm.easyeffects" ];

        # Replaces the old Home Manager activation script. Runs once per
        # user session startup to point EasyEffects at the linked presets.
        systemd.user.services.easyeffects-presets = {
          description = "Configure default EasyEffects presets";
          wantedBy = [ "default.target" ];
          serviceConfig.Type = "oneshot";
          script = ''
            rc="$HOME/.var/app/com.github.wwmm.easyeffects/config/easyeffects/db/easyeffectsrc"
            mkdir -p "$(dirname "$rc")"
            if [ -L "$rc" ]; then
              rm "$rc"
            fi
            ${kwriteconfig6} --file "$rc" --group Presets --key lastLoadedInputPreset -- Input
            ${kwriteconfig6} --file "$rc" --group Presets --key lastLoadedOutputPreset -- Output
            ${kwriteconfig6} --file "$rc" --group Window --key inputAutoloadingUsesFallback --type bool -- true
            ${kwriteconfig6} --file "$rc" --group Window --key outputAutoloadingUsesFallback --type bool -- true
            ${kwriteconfig6} --file "$rc" --group Window --key inputAutoloadingFallbackPreset -- Input
            ${kwriteconfig6} --file "$rc" --group Window --key outputAutoloadingFallbackPreset -- Output
          '';
        };
      };

    hjem = {
      files = {
        "${data}/input/Input.json".source = ./easyeffects/Input.json;
        "${data}/output/Output.json".source = ./easyeffects/Output.json;
      };
    };
  };
}
