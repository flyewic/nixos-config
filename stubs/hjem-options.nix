# Shared Hjem option tree evaluator used by both `tix.toml` and `malm run gen-stubs`.
f:
let
  lib = f.inputs.nixpkgs.lib;
  pkgs = f.inputs.nixpkgs.legacyPackages.x86_64-linux;
  hjemLib = import "${f.inputs.hjem}/lib.nix" { inherit lib pkgs; };
in
(lib.evalModules {
  specialArgs = {
    inherit pkgs;
    hjem-lib = hjemLib;
  };
  modules = [
    "${f.inputs.hjem}/modules/common/user.nix"
    f.inputs.hjem-rum.hjemModules.default
    f.inputs.nix-splice.hjemModules.default
    f.inputs.kroma.hjemModules.default
    f.inputs.chord.hjemModules.default
    f.inputs.nix-agents.hjemModules.default
    f.inputs.rigg.hjemModules.default
    {
      options.hjemRelink.hooks = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              patterns = lib.mkOption { type = lib.types.listOf lib.types.str; };
              command = lib.mkOption { type = lib.types.lines; };
            };
          }
        );
        default = { };
      };
    }
    {
      _module.args.name = "user";
      user = "user";
      directory = "/home/user";
      clobberFiles = true;
    }
  ];
}).options
