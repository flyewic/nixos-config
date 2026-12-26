export interface StarshipAppConfig {
  readonly add_newline: boolean;
  readonly format: string;
  readonly right_format: string;
  readonly username: {
    readonly show_always: boolean;
    readonly format: string;
    readonly style_user: string;
    readonly style_root: string;
  };
  readonly hostname: {
    readonly ssh_only: boolean;
    readonly ssh_symbol: string;
    readonly format: string;
    readonly style: string;
  };
  readonly directory: {
    readonly style: string;
    readonly truncation_length: number;
    readonly truncate_to_repo: boolean;
    readonly read_only: string;
    readonly read_only_style: string;
  };
  readonly git_branch: {
    readonly symbol: string;
    readonly format: string;
    readonly style: string;
  };
  readonly git_status: {
    readonly format: string;
    readonly style: string;
    readonly conflicted: string;
    readonly untracked: string;
    readonly modified: string;
    readonly staged: string;
    readonly renamed: string;
    readonly deleted: string;
    readonly stashed: string;
    readonly ahead: string;
    readonly behind: string;
    readonly diverged: string;
  };
  readonly git_state: {
    readonly format: string;
    readonly style: string;
  };
  readonly nix_shell: {
    readonly symbol: string;
    readonly format: string;
    readonly impure_msg: string;
    readonly pure_msg: string;
    readonly style: string;
  };
  readonly cmd_duration: {
    readonly min_time: number;
    readonly format: string;
    readonly style: string;
  };
  readonly jobs: {
    readonly symbol: string;
    readonly format: string;
    readonly style: string;
  };
  readonly python: {
    readonly format: string;
    readonly style: string;
    readonly detect_extensions: readonly string[];
    readonly detect_files: readonly string[];
  };
  readonly character: {
    readonly success_symbol: string;
    readonly error_symbol: string;
    readonly vimcmd_symbol: string;
  };
}
