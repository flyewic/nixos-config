# nixos-config

Dendritic NixOS configuration built on `denful/den`, `denful/import-tree`, `denful/flake-file`, `hjem` + `hjem-rum`, and `nix-wrapper-modules`.

## Architecture

- **Aspects & presets (`den`)**: Every file under `modules/aspects/` defines one `den.aspects.<name>` contributing to `nixos` and/or `hjem`. Aspects are included once on a preset or host, and `den.batteries.host-aspects` automatically projects `hjem` config to users.
- **Per-aspect inputs (`flake-file`)**: Feature inputs (`disko`, `nix-flatpak`, `zol`) are declared inside the aspect that uses them. `flake.nix` is generated with `malm run write-flake`.
- **No Home Manager (`hjem` + `hjem-rum`)**: User dotfiles and desktop configs are managed with `hjem` and `hjem-rum` directly as a NixOS module.
- **Portable wrappers (`nix-wrapper-modules`)**: `fish`, `neovim`, and `zellij` are wrapped as standalone packages (`nix run .#fish`, `nix run .#neovim`, `nix run .#zellij`) that work on any Linux machine with Nix.
- **Auto-discovered packages**: Drop custom packages in `packages/<name>/package.nix` and they are exposed under `packages` and `overlays.default`.
- **Forkable layout**: `modules/aspects/` and `modules/presets/` are generic. To fork, edit `modules/identity.nix` and `modules/hosts/`.
- **Provisioning & deploy**: Fresh installs use `nixos-anywhere` (`malm run install <host> <ip>`). Day-to-day local and remote switches use `nh`.

## Test VM

Boot the `vm` host locally in QEMU/KVM (works from any Linux host with Nix + `/dev/kvm`):

```bash
malm run run-vm
# or: nix build .#nixosConfigurations.vm.config.system.build.vm && ./result/bin/run-nixos-vm-vm
```

- Login: autologins into `flye` (`nixos`); logging out drops to `noctalia-greeter` (`root` password is also `nixos`). Wheel sudo is passwordless in the VM.
- Default compositor in the VM is `umbriel` (swap `compositor` in `modules/hosts/vm/default.nix` to test `niri`, `hyprland`, or `river`).

## Common Commands

```bash
nix develop                       # admin tools: nixos-anywhere, nh, malm, treefmt
malm run write-flake              # regenerate flake.nix after changing flake-file.inputs
malm run fmt                      # format Nix files
malm run check                    # nix flake check (all hosts, wrappers, treefmt, flake-file)
malm run install <host> <ip>      # fresh install via nixos-anywhere
malm run switch <host>            # local nh os switch
malm run deploy <host> <target>   # remote nh os switch --target-host
```

See `docs/nixos-deploy.md` for the install walkthrough, and `AGENTS.md` for the repo contract.
