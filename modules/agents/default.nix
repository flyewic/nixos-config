{ inputs, lib, ... }:
let
  skillsDir = ./skills;
  skillNames = builtins.attrNames (
    lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir skillsDir)
  );
  skills = lib.genAttrs skillNames (name: skillsDir + "/${name}");
  agentsCfg = (builtins.fromJSON (builtins.readFile ../../config/generated/apps.json)).agents;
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
              settings = agentsCfg.opencode;
            };

            claude = {
              enable = true;
              settings = agentsCfg.claude;
            };

            antigravity = {
              enable = true;
              settings = removeAttrs agentsCfg.antigravity [ "trustedWorkspaceSubdirs" ] // {
                trustedWorkspaces = map (
                  dir: "${config.directory}/${dir}"
                ) agentsCfg.antigravity.trustedWorkspaceSubdirs;
              };
            };

            gemini = {
              enable = true;
              settings = agentsCfg.gemini;
            };

            omp = {
              enable = true;
              settings = agentsCfg.omp;
            };

            grok = {
              enable = true;
              settings = agentsCfg.grok;
            };
          };
        };
      };
  };
}
