# nixos-config

Dendritic NixOS configuration built on `denful/den`, `denful/import-tree`, `denful/flake-file`, `hjem` + `hjem-rum`, and `nix-wrapper-modules`.

## Architecture

- **Layered aspects & presets (`den`)**: `modules/` is split into strict dependency rings (`hosts -> presets -> Ring 1 domains -> core`, with `flake/` for repo tooling), enforced by `modules/flake/layers.nix` in `nix flake check`. Every capability file defines one `den.aspects.<name>` contributing to `nixos` and/or `hjem`, and `den.batteries.host-aspects` automatically projects `hjem` config to users. See `docs/architecture.md`.
- **Per-aspect inputs (`flake-file`)**: Feature inputs (`disko`, `nix-flatpak`, `rigg`) are declared inside the aspect that uses them. `flake.nix` is generated with `malm run write-flake`.
- **No Home Manager (`hjem` + `hjem-rum`)**: User dotfiles and desktop configs are managed with `hjem` and `hjem-rum` directly as a NixOS module.
- **Portable wrappers (`nix-wrapper-modules`)**: `fish`, `neovim`, and `zellij` are wrapped as standalone packages (`nix run .#fish`, `nix run .#neovim`, `nix run .#zellij`) that work on any Linux machine with Nix.
- **Auto-discovered packages & `nvfetcher`**: Drop custom packages in `packages/<name>/package.nix` (with sources declared in `nvfetcher.toml` and generated into `packages/_sources/` via `malm run update-packages`) and they are exposed under `packages` and `overlays.default`. A weekly GitHub Action (`.github/workflows/update.yml`) updates `nvfetcher` sources and `flake.lock`, runs checks, and opens a PR.
- **Forkable layout**: Everything outside `modules/core/identity.nix` and `modules/hosts/` is generic (checked automatically by `layer-boundaries`). To fork, edit `modules/core/identity.nix` and `modules/hosts/`.
- **Provisioning & deploy**: Fresh installs use `nixos-anywhere` (`malm run install <host> <ip>`). Day-to-day local and remote switches use `nh`.

## Test VM

Boot the `vm` host locally in QEMU/KVM (works from any Linux host with Nix + `/dev/kvm`):

```bash
malm run vm
# or: nix build .#nixosConfigurations.vm.config.system.build.vm && ./result/bin/run-nixos-vm-vm
```

- Login: autologins into `flye` (`nixos`); logging out drops to `noctalia-greeter` (`root` password is also `nixos`). Wheel sudo is passwordless in the VM.
- Default compositor in the VM is `umbriel` (swap `compositor` in `modules/hosts/vm/default.nix` to test `niri`, `hyprland`, or `river`).

## Common Commands

```bash
nix develop                       # admin tools: nixos-anywhere, nh, malm, nvfetcher, treefmt
malm run write-flake              # regenerate flake.nix after changing flake-file.inputs
malm run update                   # update custom packages (nvfetcher) and flake.lock
malm run update-packages          # update custom packages via nvfetcher (supports -- -f <regex>)
malm run update-flake [input]     # update flake.lock (all or a single input)
malm run fmt                      # format Nix files
malm run check                    # nix flake check (all hosts, wrappers, treefmt, flake-file)
malm run install <host> <ip>      # fresh install via nixos-anywhere
malm run switch <host>            # local nh os switch
malm run deploy <host> <target>   # remote nh os switch --target-host
```

See `docs/architecture.md` for the module layer rules, `docs/nixos-deploy.md` for the install walkthrough, and `AGENTS.md` for the repo contract.
