# Custom Packages

Drop a package at `packages/<name>/package.nix` using the standard `pkgs.callPackage`
signature (`{ lib, stdenv, ... }: ...`).

`modules/packages.nix` discovers every directory here automatically and exposes it under:
- `nix build .#<name>` / `nix run .#<name>`
- `flake.overlays.default`
