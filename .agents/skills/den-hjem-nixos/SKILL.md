---
name: den-hjem-nixos
description: Rules and gotchas for editing this dendritic NixOS config using denful/den, feel-co/hjem, hjem-rum, flake-file, and nix-wrapper-modules. Load before adding or modifying aspects, presets, hosts, or wrappers.
---

# Dendritic NixOS (`den` + `hjem`) Guardrails

## 1. Check live options before writing Nix
This repo tracks `nixos-unstable` (27.05+). Options change or get removed upstream. Never write NixOS or module options from memory when you can inspect them in 2 seconds:

```bash
nix eval --impure --expr 'let f = builtins.getFlake (toString ./.); in builtins.attrNames f.nixosConfigurations.vm.options.<path>'
```

Known upstream shifts on this pin:
- `boot.initrd.systemd.enable` was removed (scripted initrd is gone; systemd initrd is always active).
- `services.scx` was replaced by `services.scx-loader` (`config.default_sched = "scx_lavd"`).
- `services.dbus.implementation` already defaults to `"broker"`.
- `flake.wrappers.fish` uses `runtimePkgs`, not `extraPackages`.

## 2. `den` scoping: host vs. user (`hjem`)
- `den.batteries.host-aspects` automatically projects **static** `hjem = ...` attributes from host-included aspects onto every user of that host.
- Parametric functions `{ host, ... }:` on `den.aspects.<name>` only run in the **host (`nixos`) scope**. A `hjem` block returned inside `{ host, ... }:` will be silently dropped.
- When `hjem` config depends on `host.*` metadata (like `host.compositor`, `host.niri.*`, `host.hyprland.*`):
  1. Put the user-scoped config in `includes = [ ({ host, user, ... }: { hjem = ...; }) ]`.
  2. Wire the parametric selector in `den.schema.user.includes` inside `modules/core/den.nix` (see `userCompositor`).
- Never re-declare `hostName` on `den.hosts.*` in `modules/core/den.nix`; `den` declares it natively.

## 3. `hjem` file pitfalls
- **Executable scripts**: `hjem` rejects `permissions` on symlinked files. Wrap scripts with `pkgs.writeScript` or `pkgs.writeShellScript` and pass `source = script;`.
- **App-mutated configs**: Apps that rewrite their own config files (like Noctalia) will collide with `hjem` unless `type = "copy"` and `clobber = true` (or `hjem.clobberByDefault = true`) are used.
- **No `home-manager`**: Do not introduce `home-manager` options or inputs.

## 4. Flake & repo hygiene
- **Track new files before evaluating**: Flakes ignore untracked files. Run `git add -N <path>` immediately after creating any new `.nix`, generated source, or asset file before running `nix flake check` or `nix build`.
- **Never hand-edit generated files**: Declare flake inputs in `flake-file.inputs` inside the aspect that needs them and run `malm run write-flake`. Declare custom package sources in `nvfetcher.toml` and run `malm run update-packages` instead of editing `packages/_sources/generated.{nix,json}` or hardcoding hashes in `packages/<name>/package.nix`.
- **Agent skills (`nix-agents`)**: Prefer wiring upstream skills from `nixpkgs` packages (`${pkgs.<pkg>}/share/skills/...`) or generating them at build time from `<tool> --skill` (as `klang` and `malm` do) instead of vendoring static `SKILL.md` copies under `modules/agents/skills/`.
- **Keep aspects generic**: Never hardcode usernames (`flye`), hostnames, disk IDs, or timezones outside `modules/core/identity.nix` and `modules/hosts/` (enforced by `modules/flake/layers.nix`). Read them from `config.identity` or `host.*`.
