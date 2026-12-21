# Getting started and deploy

Walkthrough for bootstrapping a new host with `nixos-anywhere` and `nh`.

## Prerequisites

- An admin machine with Nix (Linux/CachyOS/NixOS).
- Your admin SSH public key added to `identity.adminAuthorizedKeys` in `modules/core/identity.nix`.
- A target machine booted into the NixOS minimal ISO with SSH enabled (set a temporary root password on the live ISO with `passwd`, or add your SSH key).

## 1. Add the host

1. Boot the NixOS minimal ISO on the target and note its internal disk by-id (`ls -l /dev/disk/by-id/`) and IP address (`ip -br addr`).
2. Create `modules/hosts/<name>/{default.nix,_disk.nix,_hardware.nix}` defining `den.hosts.x86_64-linux.<name>` and `den.aspects.<name>` (include `den.aspects.boot`).
3. Verify evaluation:
   ```bash
   malm run fmt
   malm run check
   ```

## 2. Install over SSH

From your admin machine:

```bash
malm run install <host> <target-ip>
```

This runs `nixos-anywhere --generate-hardware-config nixos-facter modules/hosts/<host>/_facter.json --flake .#<host> root@<target-ip>`, partitioning with `disko` and installing NixOS. On an existing host, run `malm run facter <host>` and replace `_hardware.nix` with `hardware.facter.reportPath = ./_facter.json;`. On first boot, log in over SSH using `adminAuthorizedKeys` (or set the user password with `passwd <user>`).

## 3. Day-to-day updates

| Task | Command |
| --- | --- |
| Update custom packages (`nvfetcher`) and `flake.lock` | `malm run update` |
| Update only custom packages (`packages/_sources`) | `malm run update-packages` (or `-- -f <regex>`) |
| Update only `flake.lock` (all or one input) | `malm run update-flake [input]` |
| Local switch on the host you are sitting at | `malm run switch <host>` |
| Remote switch over SSH | `malm run deploy <host> <target>` |
| Regenerate `flake.nix` after input changes | `malm run write-flake` |
| Format and check | `malm run fmt && malm run check` |

A weekly GitHub Action (`.github/workflows/update.yml`, also triggerable manually via `workflow_dispatch`) runs `nvfetcher`, `nix flake update`, `nix flake check`, and custom package builds, then opens a PR when anything changes.

## Testing without real hardware

- **Portable wrappers on any Linux host**: `nix run .#fish`, `nix run .#neovim`, `nix run .#zellij`.
- **QEMU/KVM test VM**: `malm run vm` (login `flye` / `nixos`, passwordless sudo).
