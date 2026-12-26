{ ... }:
let
  footCfg = (import ../../../config/generated/apps.nix).foot;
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
