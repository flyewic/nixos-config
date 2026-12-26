# Module Architecture

`modules/` uses a layered, capability-oriented dendritic layout. Every `.nix` file under `modules/` (except `_`-prefixed private files) is auto-imported by `import-tree` as a `flake-parts` module, and layer boundaries are enforced in `nix flake check` by `modules/flake/layers.nix`.

## Dependency direction

Dependencies flow strictly inward:

```text
hosts (Ring 3) -> presets (Ring 2) -> Ring 1 domains -> core (Ring 0)
```

`flake/` sits outside the rings as repo/build tooling.

## Rings

| Layer | Directory | Owns | May reference |
| --- | --- | --- | --- |
| Tooling | `modules/flake/` | `flake.nix`, `checks.nix`, `layers.nix`, `lint.nix`, `tests.nix`, `devshell.nix`, `treefmt.nix`, `packages.nix` | Repo paths (e.g. `../../packages`), never `den.aspects.*` or `den.hosts.*` |
| Ring 0 | `modules/core/` | Domain contracts (`den.nix`, `hjem-relink.nix`, `identity.nix`, `theme.nix` / `kroma`, `keymaps.nix` / `chord`) and baseline OS (`boot`, `disko`, `kernel`, `keyboard`, `limine-secure-boot`, `locale`, `network`, `nh`, `nix`, `nix-ld`, `openssh`, `tpm2`, `udev`, `users`, `zram`) | `core/` only (plus dynamic `host.compositor` port dispatch in `core/den.nix`) |
| Ring 1 | `modules/services/`, `hardware/`, `desktop/`, `audio/`, `dev/`, `agents/`, `apps/`, `gaming/` | Independent capability slices (native NixOS, `hjem`, wrapped tools, or Flatpak apps grouped by purpose) | `core/` and their own domain (e.g. `hardware/nvidia-prime` -> `hardware/nvidia`), never sibling Ring 1 domains, `presets/`, or `hosts/` |
| Ring 2 | `modules/presets/` | Composition roots (`den.aspects.preset-*`) assembling `core/` + Ring 1 capabilities into machine roles | `core/`, Ring 1 domains, and `presets/`, never `hosts/` |
| Ring 3 | `modules/hosts/` | Deployment entrypoints (`den.hosts.x86_64-linux.<name>`, `_disk.nix`, `_hardware.nix`, host overrides) | Anything below |

### `dev/` subdirectories

`modules/dev/` is split into four subfolders to keep it scannable:

- `modules/dev/shells/`: `fish` (wrapper), `nushell`, `starship`, `zsh`
- `modules/dev/terminals/`: `alacritty`, `foot`, `ghostty`, `kitty`, `zellij` (wrapper)
- `modules/dev/editors/`: `neovim` (wrapper), `zed`, `kate`, `micro`, `sublime`, `vim`
- `modules/dev/tools/`: `btop`, `cli`, `devenv`, `devtools`, `fastfetch`, `git`, `malm`, `worktrunk`, `yazi`

## Enforced invariants (`modules/flake/layers.nix`)

`nix flake check` runs `checks.<system>.layer-boundaries` and fails with `file:line` errors on:

1. Stray files or unregistered top-level directories under `modules/`.
2. `den.aspects.*` or `den.hosts.*` defined in `modules/flake/`.
3. `den.hosts.*` defined outside `modules/hosts/`.
4. Non-`preset-*` aspects defined in `modules/presets/`.
5. Upward `den.aspects.*` references (including `with den.aspects; [ ... ]`) or cross-domain references between Ring 1 siblings.
6. Relative path escapes (`../`) leaving a layer directory (except `modules/flake/`).
7. Hardcoded `config.identity.username` outside `modules/core/identity.nix` and `modules/hosts/`.

## Adding something new

- **New capability**: pick the matching Ring 1 domain (by what it *does*, not how it's packaged: a Flatpak audio app goes in `modules/audio/`, a Flatpak messenger goes in `modules/apps/`).
- **New Ring 1 domain**: create `modules/<domain>/` and register `<domain> = ring1;` in `modules/flake/layers.nix`.
- **Companion assets**: keep non-Nix configs/scripts next to their aspect (e.g. `modules/audio/klang/`, `modules/dev/shells/fish/`). `import-tree` ignores non-`.nix` files and `_`-prefixed paths.
