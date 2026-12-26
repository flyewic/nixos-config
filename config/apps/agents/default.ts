import type { AgentsAppConfig } from "../../types/agents.ts";

export const agents = {
  opencode: {
    $schema: "https://opencode.ai/config.json",
  },
  claude: {
    model: "opus",
    theme: "dark-ansi",
    enabledPlugins: {
      "rust-analyzer-lsp@claude-plugins-official": true,
    },
  },
  antigravity: {
    allowNonWorkspaceAccess: true,
    altScreenMode: "always",
    model: "Gemini Neon (Medium)",
    permissions: {
      allow: [
        "command(git log)",
        "command(git show)",
        "command(ls)",
        "command(tar)",
        "command(grep)",
      ],
    },
    runningLightSpeed: "fast",
    showFeedbackSurvey: false,
    toolPermission: "always-proceed",
    trustedWorkspaceSubdirs: ["Projects", "Projects/nixos-config"],
    useG1Credits: true,
  },
  gemini: {
    security: {
      auth: {
        selectedType: "oauth-personal",
      },
    },
  },
  omp: {
    setupVersion: 3,
    modelRoles: {
      default: "opencode-go/deepseek-v4.1-flash:high",
    },
    theme: {
      dark: "anthracite",
    },
    update: {
      auto: false,
    },
    claudeResets: {
      autoRedeem5h: "yes",
    },
    dev: {
      autoqaConsent: "denied",
    },
  },
  grok: {
    cli: {
      installer: "internal",
    },
    marketplace: {
      default_skills_installs_purged: true,
      official_marketplace_auto_installed: true,
      sources: [
        {
          name: "xAI Official",
          git: "https://github.com/xai-org/plugin-marketplace.git",
        },
      ],
    },
    ui: {
      max_thoughts_width: 120,
      fork_secondary_model: "grok-4.6",
      yolo: false,
      compact_mode: false,
      permission_mode: "always-approve",
    },
    privacy: {
      privacy_banner_acked: "2026-09-04T17:38:53Z",
    },
  },
} satisfies AgentsAppConfig;
