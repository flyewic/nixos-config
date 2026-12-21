---
name: nixos-vm-verify
description: Verification, packaging, and QEMU VM debugging workflow for this NixOS repo. Load before claiming any config, compositor, package, or theme fix is working.
---

# Verification & QEMU VM Guardrails

## 1. Never claim a fix works without verifying the actual artifact
Do not tell the user something is fixed until you have verified the generated output AND rebuilt:
1. `nix fmt`
2. `nix flake check` (evaluates all 4 hosts, treefmt, and `check-flake-file`)
3. `malm run build-vm` (`nix build .#nixosConfigurations.vm.config.system.build.vm`) whenever testing VM behavior

If you edited a generated config (Niri, Noctalia, systemd units, greetd), inspect the built derivation or run the tool's own validator before asking the user to boot the VM.

## 2. Validate generated configs directly
- **Niri**: Never append duplicate top-level `input { ... }` or `debug { ... }` blocks. Inject into existing blocks and validate the generated file with `niri validate -c <store-path>`.
- **Noctalia plugins**: Run `noctalia plugins lint <plugin-dir>` after every `.luau` or `plugin.toml` edit.
- **Desktop app binaries**: Before wiring a launcher button or keybind, inspect the package's `.desktop` file (`Exec=`) to confirm the actual GUI binary name (e.g. `klang-gui`, not `klang-desktop`).

## 3. Custom packages & binary cache awareness
- Check `nixpkgs` first (e.g. `herdr-core`, `herdr-desktop`, and `worktrunk` are in `nixpkgs` and Hydra-cached, including upstream agent skills under `$out/share/skills/`).
- For packages outside `nixpkgs` (like `klang`, `opencode-desktop`), prefer prebuilt release binaries (with `autoPatchelfHook` / `makeWrapper`) over slow uncached Rust/Bun source builds, and declare their sources in `nvfetcher.toml` (`malm run update-packages`) rather than hardcoding versions and hashes.
- Before adding a flake input that compiles from source, check whether it has a binary cache or warn the user about build time first.
- Verify packaged binaries actually run (`nix run .#<pkg> -- --version` or `ldd` on wrapped binaries) so missing shared libraries (like `alsa-lib`) are caught immediately.

## 4. QEMU/KVM + Virgl Wayland specifics
- Use `-display sdl,gl=on` (not `gtk,gl=on`), `WLR_NO_HARDWARE_CURSORS=1`, and Niri's `debug { disable-cursor-plane }` to prevent flipped/double hardware cursors under Virgl.
- Keep `modules/hosts/vm/_qemu.nix` wrapping QEMU with Nix Mesa so `malm run vm` works from non-NixOS hosts (like CachyOS) where `/run/opengl-driver` does not exist.
