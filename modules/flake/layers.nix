# Architectural layer boundary check for `modules/`.
#
# Dependency direction flows strictly inward:
#   hosts (Ring 3) -> presets (Ring 2) -> Ring 1 domains -> core (Ring 0)
#   flake (Tooling) sits outside the rings and defines repo/build plumbing only.
{ config, self, ... }:
let
  ring1 = {
    rank = 1;
    canDefineAspects = true;
    canDefineHosts = false;
    canEscapeDir = false;
  };

  layerSpec = {
    username = config.identity.username;
    layers = {
      flake = {
        rank = -1;
        canDefineAspects = false;
        canDefineHosts = false;
        canEscapeDir = true;
      };
      core = {
        rank = 0;
        canDefineAspects = true;
        canDefineHosts = false;
        canEscapeDir = false;
      };
      services = ring1;
      hardware = ring1;
      desktop = ring1;
      audio = ring1;
      dev = ring1;
      agents = ring1;
      apps = ring1;
      gaming = ring1;
      presets = {
        rank = 2;
        canDefineAspects = true;
        canDefineHosts = false;
        canEscapeDir = false;
        aspectPrefix = "preset-";
      };
      hosts = {
        rank = 3;
        canDefineAspects = true;
        canDefineHosts = true;
        canEscapeDir = false;
      };
    };
  };
in
{
  # type: perSystem :: PerSystemFn
  perSystem =
    { pkgs, ... }:
    {
      checks.layer-boundaries =
        pkgs.runCommandLocal "layer-boundaries"
          {
            nativeBuildInputs = [ pkgs.bun ];
            LAYER_SPEC = builtins.toJSON layerSpec;
            MODULES_DIR = "${self}/modules";
          }
          ''
            bun run ${self}/tools/src/check-layers.ts
            touch $out
          '';
    };
}
