{ ... }:
let
  fuzzelCfg = (builtins.fromJSON (builtins.readFile ../../config/generated/apps.json)).fuzzel;
in
{
  den.aspects.fuzzel.hjem = {
    rum.programs.fuzzel = {
      enable = true;
      settings = fuzzelCfg;
    };
  };
}
