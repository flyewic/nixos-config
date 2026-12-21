{ inputs, ... }:
{
  flake-file.inputs.malm = {
    url = "github:flyewic/malm";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.malm = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          inputs.malm.packages.${pkgs.stdenv.hostPlatform.system}.malm
        ];
      };

    hjem =
      { pkgs, ... }:
      {
        agents.commandSkills.malm = {
          package = inputs.malm.packages.${pkgs.stdenv.hostPlatform.system}.malm;
          description = "Manage per-project and global dev environments and DAG tasks with `malm` (`malm.toml`, `malm.luau`, `malm.lock`, tools, native libraries, backends, tasks, ephemeral shells, validation, and cache cleanup). Use when adding, removing, updating, searching, running tasks, or troubleshooting packages or dev environments managed by `malm`.";
        };
      };
  };
}
