---
name: nix-flakes
description: Write, review, and debug Nix flakes (`flake.nix`, `devShells`, `packages`, Linux GUI/media wrappers, and NixOS integration) without missing toolchain deps, deprecated attrs, or sandbox/runtime pitfalls.
---

# Nix Flakes Guide

Use this checklist whenever creating, editing, or reviewing a `flake.nix`.

## 1. Make `devShells` Self-Contained

Never assume the host has `rustup`, `node`, `gcc`, or global libraries installed.

- **Include the full toolchain:** For Rust repos, explicitly include `cargo`, `rustc`, `rustfmt`, `clippy`, and `pkg-config` (matching `rust-toolchain.toml` when possible).
- **Include all link-time native libs:** Don't rely on transitive propagation from `gtk4` or similar meta-packages. Explicitly list libraries referenced by linker response files or `pkg-config` (e.g. `openssl`, `harfbuzz`, `fontconfig`, `vulkan-loader`, `libxkbcommon`, `wayland`, `libx11`, `libGL`).
- **Verify without host leakage:** Confirm `nix develop --command sh -c 'rustc --version && cargo --version'` works cleanly and check `flake.lock` is valid JSON (never a 0-byte placeholder).
- **Track new files:** Nix flakes ignore untracked files in git repos. Run `git add -N <path>` before `nix build`, `nix eval`, or `nix develop`.

## 2. Use Current `nixpkgs` Conventions

- Use `pkgs.stdenv.hostPlatform.isLinux`, `.isDarwin`, and `.system` (never deprecated `stdenv.isLinux` / `stdenv.isDarwin`).
- Use `pkgs.libx11` instead of deprecated `pkgs.xorg.libX11`.
- Prefer `nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable"` (or the repo's pinned channel) and `inputs.nixpkgs.follows = "nixpkgs"` when consuming flakes in a NixOS config.

## 3. Linux GUI, Media, and Audio Runtime Wiring

When packaging or developing GTK4, GStreamer, Wayland, or OpenGL apps on NixOS:

- **TLS / HTTPS in GIO & GStreamer (`souphttpsrc`):** Add `pkgs.glib-networking` and export:
  ```nix
  GIO_EXTRA_MODULES="${pkgs.glib-networking}/lib/gio/modules"
  ```
- **GStreamer plugins + native PipeWire audio:** Include `pkgs.pipewire` (provides `libgstpipewire.so` / `pipewiresink`) alongside `gst_all_1.{gstreamer,gst-plugins-base,gst-plugins-good,gst-plugins-bad,gst-plugins-ugly,gst-libav}` and export:
  ```nix
  GST_PLUGIN_SYSTEM_PATH_1_0 = pkgs.lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" ([
    pkgs.pipewire
  ] ++ (with pkgs.gst_all_1; [
    gstreamer gst-plugins-base gst-plugins-good gst-plugins-bad gst-plugins-ugly gst-libav
  ]));
  ```
  Without `pkgs.pipewire`, GStreamer falls back to `pulsesink` (`pipewire-pulse`), which adds audio buffering and teardown lag.
- **Wayland / EGL / Mesa:** Keep `wayland` from the same `nixpkgs` as the host/deps (a stale Wayland like 1.22 breaks modern Mesa EGL with `undefined symbol: wl_fixes_interface`). When running unpatched binaries with `LD_LIBRARY_PATH`, include `/run/opengl-driver/lib` if present on NixOS.

## 4. Packaging Apps (`packages.<system>.default`)

- **Prefer pure source builds** (`rustPlatform.buildRustPackage`, `crane`, `buildNpmPackage`) whenever the build system supports offline vendored dependencies inside Nix's sandbox.
- **For hybrid/prebuilt toolchains** (like `nsh`, Flutter, or Electron apps whose packager downloads runtimes at build time): package the versioned release tarball with `fetchurl`, `autoPatchelfHook`, `wrapGAppsHook4`, and `makeWrapper`.
- **Wrap in `preFixup`, not `installPhase`:** When using `wrapGAppsHook4` with `dontWrapGApps = true`, call `makeWrapper ... "''${gappsWrapperArgs[@]}"` in `preFixup`. `gappsWrapperArgsHook` runs *after* `installPhase`, so `gappsWrapperArgs` is empty during `installPhase`.
- **Complete desktop integration:**
  - Install `.desktop` into `$out/share/applications/<app-id>.desktop` with matching `Icon=<app-id>` and `StartupWMClass=<app-id>`.
  - Install icons into `$out/share/icons/hicolor/scalable/apps/` and/or `256x256/apps/`, plus AppStream metainfo into `$out/share/metainfo/`.
  - Set `meta.mainProgram` so `nix run` works directly.
- **Clean local release builds:** If packaging locally on a dev machine, pass `--remap-path-prefix=$HOME=/build` in `RUSTFLAGS` and strip build RPATHs (`patchelf --remove-rpath`) so local usernames/paths aren't baked into release binaries.

## 5. Verification Before Finishing

1. Run `nix build .#default --no-link --print-out-paths` and confirm `auto-patchelf: 0 dependencies could not be satisfied`.
2. Smoke-test launching `$OUT/bin/<app>` and check `$OUT/share/applications/` and `$OUT/share/icons/`.
3. Check `nix develop --command` has every required compiler, linter, and `pkg-config` library without relying on host tools.
