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
    { config, ... }:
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
              toolPermission = "always-proceed";
              trustedWorkspaces = [
                "${config.directory}/Projects"
                "${config.directory}/Projects/nixos-config"
              ];
              useG1Credits = true;
            };
          };

          gemini = {
            enable = true;
            settings = {
              security.auth.selectedType = "oauth-personal";
            };
          };

          omp = {
            enable = true;
            settings = {
              setupVersion = 3;
              modelRoles.default = "opencode-go/deepseek-v4.1-flash:high";
              theme.dark = "anthracite";
              update.auto = false;
              claudeResets.autoRedeem5h = "yes";
              dev.autoqaConsent = "denied";
            };
          };

          grok = {
            enable = true;
            settings = {
              cli.installer = "internal";
              marketplace = {
                default_skills_installs_purged = true;
                official_marketplace_auto_installed = true;
                sources = [
                  {
                    name = "xAI Official";
                    git = "https://github.com/xai-org/plugin-marketplace.git";
                  }
                ];
              };
              ui = {
                max_thoughts_width = 120;
                fork_secondary_model = "grok-4.6";
                yolo = false;
                compact_mode = false;
                permission_mode = "always-approve";
              };
              privacy.privacy_banner_acked = "2026-09-04T17:38:53Z";
            };
          };
        };
      };
    };
}
