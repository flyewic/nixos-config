{ self, ... }:
let
  zedCfg = (builtins.fromJSON (builtins.readFile ../../../config/generated/apps.json)).zed;
in
{
  den.aspects.zed = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          luau-lsp
          self.packages.${pkgs.stdenv.hostPlatform.system}.tix
        ];
      };

    hjem =
      { lib, pkgs, ... }:
      let
        tixPkg = self.packages.${pkgs.stdenv.hostPlatform.system}.tix;
      in
      {
        rum.programs.zed = {
          enable = true;

          settings = lib.recursiveUpdate zedCfg.settings {
            auto_install_extensions = lib.genAttrs zedCfg.extensions (_: true);
            lsp = {
              luau-lsp = {
                settings = {
                  binary = {
                    path = lib.getExe pkgs.luau-lsp;
                  };
                };
              };
              # Zed's nix extension binds `nil` and `nixd`; point `nil` at `tix lsp`.
              nil = {
                binary = {
                  path = lib.getExe tixPkg;
                  arguments = [ "lsp" ];
                };
              };
            };
          };
        };
      };
  };
}
