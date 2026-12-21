{ lib, self, ... }:
let
  appDir = ./herdr/herdr-app;

  # Recursively copy every file under a subdirectory of ./herdr/herdr-app
  # into `xdg.config.files."herdr-app/<subDir>/<rel>"`.
  # Copy instead of symlinking because herdr-app rejects paths that
  # canonicalize outside `~/.config/herdr-app` (e.g. into `/nix/store`).
  mapSubDir =
    subDir:
    let
      root = appDir + "/${subDir}";
      rootStr = toString root + "/";
      files = lib.filesystem.listFilesRecursive root;
    in
    builtins.listToAttrs (
      map (f: {
        name = "herdr-app/${subDir}/${lib.removePrefix rootStr (toString f)}";
        value = {
          type = "copy";
          permissions = "0644";
          source = f;
        };
      }) files
    );
in
{
  den.aspects.herdr = {
    nixos =
      { pkgs, ... }:
      let
        custom = self.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        environment.systemPackages = [
          custom.herdr-core
          custom.herdr-app
        ];
      };

    hjem.xdg.config.files = {
      "herdr-core/config.toml".source = ./herdr/herdr-core/config.toml;
      # Copy mutable JSON configs as writable so herdr-app can save UI changes cleanly.
      "herdr-app/settings.json" = {
        type = "copy";
        permissions = "0644";
        source = ./herdr/herdr-app/settings.json;
      };
      "herdr-app/keys.json" = {
        type = "copy";
        permissions = "0644";
        source = ./herdr/herdr-app/keys.json;
      };
    }
    // mapSubDir "layouts"
    // mapSubDir "mods";
  };
}
