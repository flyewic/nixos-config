{ inputs, lib, ... }:
let
  starshipCfg = (builtins.fromJSON (builtins.readFile ../../../config/generated/apps.json)).starship;
  fallbackPalette = inputs.kroma.lib.targets.mkStarshipPalette (
    inputs.kroma.lib.mkPalette {
      scheme = inputs.kroma.lib.palettes.dark-discord;
      name = "dark-discord";
    }
  );
in
{
  den.aspects.starship.hjem = {
    rum.programs.starship = {
      enable = true;
      integrations = {
        nushell.enable = true;
        zsh.enable = true;
      };
      settings = starshipCfg // {
        # Fallback for hosts without `theme` (e.g. preset-builder); overridden by kroma's mkDefault.
        palette = lib.mkOptionDefault "dark-discord";
        palettes."dark-discord" = lib.mapAttrs (_: lib.mkOptionDefault) fallbackPalette;
      };
    };
  };
}
