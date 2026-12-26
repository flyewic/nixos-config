{ ... }:
let
  alacrittyCfg =
    (builtins.fromJSON (builtins.readFile ../../../config/generated/apps.json)).alacritty;
in
{
  den.aspects.alacritty.hjem = {
    rum.programs.alacritty = {
      enable = true;
      settings = alacrittyCfg;
    };
  };
}
