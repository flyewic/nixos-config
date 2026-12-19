# Getting started and deploy

Walkthrough for bootstrapping a new host with `nixos-anywhere` and `nh`.

## Prerequisites

- An admin machine with Nix (Linux/CachyOS/NixOS).
- Your admin SSH public key added to `identity.adminAuthorizedKeys` in `modules/identity.nix`.
- A target machine booted into the NixOS minimal ISO with SSH enabled (set a temporary root password on the live ISO with `passwd`, or add your SSH key).

## 1. Add the host

1. Boot the NixOS minimal ISO on the target and note its internal disk by-id (`ls -l /dev/disk/by-id/`) and IP address (`ip -br addr`).
2. Create `modules/hosts/<name>/{default.nix,_disk.nix,_hardware.nix}` defining `den.hosts.x86_64-linux.<name>` and `den.aspects.<name>`.
3. Verify evaluation:
   ```bash
   just fmt
   just check
   ```

## 2. Install over SSH

From your admin machine:

```bash
just install <host> <target-ip>
```

This runs `nixos-anywhere --flake .#<host> root@<target-ip>`, partitioning with `disko` and installing NixOS. On first boot, log in over SSH using `adminAuthorizedKeys` (or set the user password with `passwd <user>`).

## 3. Day-to-day updates

| Task | Command |
| --- | --- |
| Local switch on the host you are sitting at | `just switch <host>` |
| Remote switch over SSH | `just deploy <host> <target>` |
| Regenerate `flake.nix` after input changes | `just write-flake` |
| Format and check | `just fmt && just check` |

## Testing without real hardware

- **Portable wrappers on any Linux host**: `nix run .#fish`, `nix run .#neovim`, `nix run .#zellij`.
- **QEMU/KVM test VM**: `just run-vm` (login `flye` / `nixos`, passwordless sudo).
