{ ... }:
let
  kittyCfg = (import ../../../config/generated/apps.nix).kitty;
in
{
  den.aspects.kitty.hjem = {
    rum.programs.kitty = {
      enable = true;
      settings = kittyCfg;
    };
  };
}
