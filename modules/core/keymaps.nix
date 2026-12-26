{ inputs, ... }:
let
  keymapsCfg = (builtins.fromJSON (builtins.readFile ../../config/generated/core.json)).keymaps;
  lockBind = keymapsCfg.wm.lockBind;
  chordConfig =
    { config, ... }:
    {
      chord = {
        enable = true;
        inherit (keymapsCfg) editor terminal;
        wm =
          removeAttrs keymapsCfg.wm [
            "lockBind"
            "exec"
          ]
          // {
            exec = keymapsCfg.wm.exec ++ [
              {
                key = if config.chord.modKey == "alt" then lockBind.altModKey else lockBind.defaultKey;
                inherit (lockBind) cmd desc;
              }
            ];
          };
      };
    };
in
{
  flake-file.inputs.chord = {
    url = "github:flyewic/chord";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.keymaps = {
    nixos = {
      imports = [
        inputs.chord.nixosModules.default
        chordConfig
      ];
      chord.hjemIntegration.enable = false;
    };

    hjem = {
      imports = [
        inputs.chord.hjemModules.default
        chordConfig
      ];
    };
  };
}
