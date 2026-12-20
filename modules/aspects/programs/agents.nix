{ lib, ... }:
let
  skillsDir = ./agents/skills;
  skillNames = builtins.attrNames (
    lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir skillsDir)
  );
  skills = lib.genAttrs skillNames (name: skillsDir + "/${name}");
in
{
  flake-file.inputs.nix-agents = {
    url = "github:flyewic/nix-agents";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.agents.hjem = {
    agents = {
      enable = true;
      builtinSkills.nixAgents.enable = true;

      rules = [ ./agents/rules/global.md ];
      inherit skills;

      harnesses = {
        opencode.enable = true;
        claude.enable = true;
        antigravity.enable = true;
      };
    };
  };
}
