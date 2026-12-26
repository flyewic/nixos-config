{ self, ... }:
let
  zedCfg = (import ../../../config/generated/apps.nix).zed;
in
{
  den.aspects.zed = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          luau-lsp
          self.packages.${pkgs.stdenv.hostPlatform.system}.tix
        ];
      };

    # type: hjem :: HjemModule
    hjem =
      { lib, pkgs, ... }:
      let
        tixPkg = self.packages.${pkgs.stdenv.hostPlatform.system}.tix;
      in
      {
        xdg.config.files."zed/settings.json".type = "copy";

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
