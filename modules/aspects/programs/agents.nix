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

  den.aspects.agents.hjem =
    { config, pkgs, ... }:
    let
      agyStatusline = pkgs.writeShellApplication {
        name = "agy-statusline";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gnused
          pkgs.jq
          pkgs.sqlite
        ];
        text = builtins.readFile ./agents/agy-statusline.sh;
      };
    in
    {
      agents = {
        enable = true;
        builtinSkills.nixAgents.enable = true;

        rules = [ ./agents/rules/global.md ];
        inherit skills;

        harnesses = {
          opencode = {
            enable = true;
            settings = {
              "$schema" = "https://opencode.ai/config.json";
            };
          };

          claude = {
            enable = true;
            settings = {
              model = "opus";
              theme = "dark-ansi";
              enabledPlugins = {
                "rust-analyzer-lsp@claude-plugins-official" = true;
              };
            };
          };

          antigravity = {
            enable = true;
            settings = {
              allowNonWorkspaceAccess = true;
              altScreenMode = "always";
              copyOnSelect = false;
              model = "Gemini 4 Neon (Medium)";
              permissions.allow = [
                "command(git log)"
                "command(git show)"
                "command(ls)"
                "command(tar)"
                "command(grep)"
              ];
              runningLightSpeed = "fast";
              showFeedbackSurvey = false;
              statusLine = {
                type = "command";
                command = "${agyStatusline}/bin/agy-statusline";
                enabled = true;
                stack_with_default = true;
              };
              toolPermission = "always-proceed";
              trustedWorkspaces = [
                "${config.directory}/Projects"
                "${config.directory}/Projects/nixos-config"
              ];
              useG1Credits = true;
            };
          };
        };
      };
    };
}
