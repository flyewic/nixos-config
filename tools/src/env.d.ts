// Minimal ambient declarations for zero-dependency Bun + Node stdlib usage
// inside hermetic Nix sandboxes (no node_modules required).

declare interface ImportMeta {
  readonly main: boolean;
  readonly dir: string;
}

declare namespace Bun {
  const argv: string[];
  namespace TOML {
    function parse(input: string): unknown;
  }
  function spawnSync(options: {
    readonly cmd: readonly string[];
    readonly stdout?: "inherit" | "pipe" | "ignore";
    readonly stderr?: "inherit" | "pipe" | "ignore";
    readonly stdin?: "inherit" | "pipe" | "ignore";
  }): {
    readonly exitCode: number;
    readonly success: boolean;
    readonly stdout: Uint8Array;
    readonly stderr: Uint8Array;
  };
}

declare module "node:fs" {
  export interface Dirent {
    readonly name: string;
    isDirectory(): boolean;
    isFile(): boolean;
  }
  export interface Stats {
    readonly mtimeMs: number;
    isFile(): boolean;
    isDirectory(): boolean;
  }
  export function existsSync(path: string): boolean;
  export function statSync(path: string): Stats;
  export function realpathSync(path: string): string;
  export function readdirSync(path: string, options: { withFileTypes: true }): Dirent[];
  export function readFileSync(path: string, encoding: "utf-8"): string;
  export function readFileSync(path: string): Uint8Array;
  export function writeFileSync(path: string, data: string | Uint8Array, options?: { mode?: number }): void;
  export function mkdirSync(path: string, options?: { recursive?: boolean }): void;
  export function rmSync(path: string, options?: { recursive?: boolean; force?: boolean }): void;
  export function renameSync(oldPath: string, newPath: string): void;
  export function chmodSync(path: string, mode: number): void;
  export function mkdtempSync(prefix: string): string;
}

declare module "node:os" {
  export function tmpdir(): string;
  export function userInfo(): { readonly username: string; readonly homedir: string };
}

declare module "node:path" {
  export function join(...paths: string[]): string;
  export function resolve(...paths: string[]): string;
  export function relative(from: string, to: string): string;
  export function dirname(p: string): string;
  export function basename(p: string, suffix?: string): string;
  export const sep: string;
}

declare module "node:process" {
  export const argv: string[];
  export const env: Record<string, string | undefined>;
  export function exit(code?: number): never;
}

declare module "bun:test" {
  export function describe(name: string, fn: () => void): void;
  export function test(name: string, fn: () => void | Promise<void>): void;
  export function expect<T>(actual: T): {
    toBe(expected: T): void;
    toEqual(expected: T): void;
    toContain(item: unknown): void;
    toHaveLength(length: number): void;
  };
}
