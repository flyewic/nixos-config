export type HjemFileType = "symlink" | "copy";

export interface HjemFileEntry {
  readonly target: string;
  readonly source: string;
  readonly type: HjemFileType;
  readonly clobber?: boolean;
  readonly permissions?: string;
}

export interface HjemManifest {
  readonly version: number;
  readonly files: readonly HjemFileEntry[];
}

export interface ParityMismatch {
  readonly target: string;
  readonly nixos: HjemFileEntry;
  readonly standalone: HjemFileEntry;
}

export interface ParityResult {
  readonly ok: boolean;
  readonly count: number;
  readonly onlyInNixos: readonly string[];
  readonly onlyInStandalone: readonly string[];
  readonly mismatches: readonly ParityMismatch[];
}

export interface RenderedCheckResult {
  readonly ok: boolean;
  readonly checkedJson: number;
  readonly checkedToml: number;
  readonly checkedText: number;
  readonly errors: readonly string[];
}
