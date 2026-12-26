{ ... }:
let
  ghosttyCfg = (import ../../../config/generated/apps.nix).ghostty;
in
{
  den.aspects.ghostty.hjem = {
    rum.programs.ghostty = {
      enable = true;
      settings = ghosttyCfg;
    };
  };
}
