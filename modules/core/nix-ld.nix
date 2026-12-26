{
  # type: nixos :: NixosModule
  den.aspects.nix-ld.nixos =
    { pkgs, ... }:
    {
      # Dynamic linker shim at /lib64/ld-linux-x86-64.so.2 so unpatched Linux
      # binaries (Python/uv wheels, npm/bun addons, LSPs, CLI tarballs) run
      # without polluting global LD_LIBRARY_PATH.
      # NixOS already merges base libraries (stdenv.cc.cc, zlib, zstd, openssl,
      # curl, libxml2, systemd, xz, util-linux, etc.); add common headless extras.
      programs.nix-ld = {
        enable = true;
        libraries = with pkgs; [
          expat
          fuse3
          glib
          gmp
          icu
          libffi
          ncurses
          readline
          sqlite
        ];
      };
    };
}
