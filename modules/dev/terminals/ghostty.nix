{ ... }:
let
  ghosttyCfg = (builtins.fromJSON (builtins.readFile ../../../config/generated/apps.json)).ghostty;
in
{
  den.aspects.ghostty.hjem = {
    rum.programs.ghostty = {
      enable = true;
      settings = ghosttyCfg;
    };
  };
}
