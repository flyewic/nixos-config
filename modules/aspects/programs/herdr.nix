{ lib, self, ... }:
let
  appDir = ./herdr/herdr-app;

  # Recursively map every file under a subdirectory of ./herdr/herdr-app
  # into `xdg.config.files."herdr-app/<subDir>/<rel>"`.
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
      # Copy mutable JSON configs so herdr-app can still save UI changes cleanly.
      "herdr-app/settings.json" = {
        type = "copy";
        source = ./herdr/herdr-app/settings.json;
      };
      "herdr-app/keys.json" = {
        type = "copy";
        source = ./herdr/herdr-app/keys.json;
      };
    }
    // mapSubDir "themes"
    // mapSubDir "layouts"
    // mapSubDir "mods";
  };
}
