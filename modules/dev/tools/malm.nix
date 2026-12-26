{ inputs, lib, ... }:
{
  flake-file.inputs.malm = {
    url = "github:flyewic/malm";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.malm = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          inputs.malm.packages.${pkgs.stdenv.hostPlatform.system}.malm
        ];
      };

    # type: hjem :: HjemModule
    hjem =
      { options, pkgs, ... }:
      let
        toml = pkgs.formats.toml { };
      in
      {
        config = {
          xdg.config.files."malm/config.toml".source = toml.generate "malm-config.toml" {
            settings.auto_build = true;
          };
        }
        // lib.optionalAttrs (options ? agents) {
          agents.commandSkills.malm = {
            package = inputs.malm.packages.${pkgs.stdenv.hostPlatform.system}.malm;
            description = "Manage per-project and global dev environments and DAG tasks with `malm` (`malm.toml`, `malm.luau`, `malm.lock`, tools, native libraries, backends, tasks, ephemeral shells, validation, and cache cleanup). Use when adding, removing, updating, searching, running tasks, or troubleshooting packages or dev environments managed by `malm`.";
          };
        };
      };
  };
}
