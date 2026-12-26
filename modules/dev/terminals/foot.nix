{ ... }:
let
  footCfg = (builtins.fromJSON (builtins.readFile ../../../config/generated/apps.json)).foot;
in
{
  den.aspects.foot = {
    nixos = {
      environment.sessionVariables.TERMINAL = "foot";
    };

    hjem = {
      rum.programs.foot = {
        enable = true;
        settings = footCfg;
      };
    };
  };
}
