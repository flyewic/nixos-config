{ ... }:
let
  alacrittyCfg = (import ../../../config/generated/apps.nix).alacritty;
in
{
  den.aspects.alacritty.hjem = {
    rum.programs.alacritty = {
      enable = true;
      settings = alacrittyCfg;
    };
  };
}
