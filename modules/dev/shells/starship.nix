{ inputs, lib, ... }:
let
  starshipCfg = (import ../../../config/generated/apps.nix).starship;
  themeName = (import ../../../config/generated/core.nix).theme.name;
  fallbackPalette = inputs.kroma.lib.targets.mkStarshipPalette (
    inputs.kroma.lib.mkPalette {
      scheme = inputs.kroma.lib.palettes.${themeName};
      name = themeName;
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
        palette = lib.mkOptionDefault themeName;
        palettes.${themeName} = lib.mapAttrs (_: lib.mkOptionDefault) fallbackPalette;
      };
    };
  };
}
