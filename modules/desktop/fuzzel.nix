{ ... }:
let
  fuzzelCfg = (import ../../config/generated/apps.nix).fuzzel;
in
{
  den.aspects.fuzzel.hjem = {
    rum.programs.fuzzel = {
      enable = true;
      settings = fuzzelCfg;
    };
  };
}
