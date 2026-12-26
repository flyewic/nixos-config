export interface AgentsAppConfig {
  readonly opencode: { readonly $schema: string };
  readonly claude: {
    readonly model: string;
    readonly theme: string;
    readonly enabledPlugins: Readonly<Record<string, boolean>>;
  };
  readonly antigravity: {
    readonly allowNonWorkspaceAccess: boolean;
    readonly altScreenMode: "always" | "auto" | "never";
    readonly model: string;
    readonly permissions: { readonly allow: readonly string[] };
    readonly runningLightSpeed: "fast" | "normal";
    readonly showFeedbackSurvey: boolean;
    readonly toolPermission: string;
    readonly trustedWorkspaceSubdirs: readonly string[];
    readonly useG1Credits: boolean;
  };
  readonly gemini: {
    readonly security: { readonly auth: { readonly selectedType: string } };
  };
  readonly omp: {
    readonly setupVersion: number;
    readonly modelRoles: Readonly<Record<string, string>>;
    readonly theme: { readonly dark: string };
    readonly update: { readonly auto: boolean };
    readonly claudeResets: { readonly autoRedeem5h: "yes" | "no" };
    readonly dev: { readonly autoqaConsent: "allowed" | "denied" };
  };
  readonly grok: {
    readonly cli: { readonly installer: string };
    readonly marketplace: {
      readonly default_skills_installs_purged: boolean;
      readonly official_marketplace_auto_installed: boolean;
      readonly sources: readonly { readonly name: string; readonly git: string }[];
    };
    readonly ui: {
      readonly max_thoughts_width: number;
      readonly fork_secondary_model: string;
      readonly yolo: boolean;
      readonly compact_mode: boolean;
      readonly permission_mode: string;
    };
    readonly privacy: { readonly privacy_banner_acked: string };
  };
}
