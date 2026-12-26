{ ... }:
let
  kittyCfg = (builtins.fromJSON (builtins.readFile ../../../config/generated/apps.json)).kitty;
in
{
  den.aspects.kitty.hjem = {
    rum.programs.kitty = {
      enable = true;
      settings = kittyCfg;
    };
  };
}
