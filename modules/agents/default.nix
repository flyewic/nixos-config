{ inputs, lib, ... }:
let
  skillsDir = ./skills;
  skillNames = builtins.attrNames (
    lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir skillsDir)
  );
  skills = lib.genAttrs skillNames (name: skillsDir + "/${name}");
in
{
  flake-file.inputs = {
    nix-agents = {
      url = "github:flyewic/nix-agents";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Keep llm-agents on its own nixpkgs pin so cache.numtide.com binary cache hits.
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  den.aspects.agents = {
    nixos = {
      nix.settings = {
        extra-substituters = [ "https://cache.numtide.com" ];
        extra-trusted-public-keys = [
          "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        ];
      };
    };

    # type: hjem :: HjemModule
    hjem =
      { config, ... }:
      {
        imports = [ inputs.nix-agents.hjemModules.default ];

        agents = {
          enable = true;
          # Aspects register their own `agents.skillPackages` so Hjem eval
          # doesn't pull in all of `environment.systemPackages`.
          autoCollectSkills = false;
          builtinSkills.nixAgents.enable = true;

          rules = [ ./rules/global.md ];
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
                model = "Gemini Neon (Medium)";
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
                  "${config.directory}/nixos-config"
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
  };
}
