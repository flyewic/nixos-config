# Custom Packages

Drop a package at `packages/<name>/package.nix` using the standard `pkgs.callPackage`
signature (`{ lib, stdenv, ... }: ...`).

`modules/flake/packages.nix` discovers every directory here containing `package.nix` automatically and exposes it under:
- `nix build .#<name>` / `nix run .#<name>`
- `flake.overlays.default`

## Source updates (`nvfetcher`)

Upstream versions and hashes live in `nvfetcher.toml` and are generated into `packages/_sources/generated.{nix,json}` by:

```bash
malm run update-packages
```

Packages consume their source via `sources ? callPackage ../_sources/generated.nix { }` and `inherit (sources.<name>) pname version src;`.
