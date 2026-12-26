{ self, ... }:
let
  extensions = [
    "dark-discord"
    "dockerfile"
    "env"
    "fish"
    "golangci-lint"
    "html"
    "ini"
    "just"
    "kdl"
    "lua"
    "luau"
    "min-theme"
    "nginx"
    "nix"
    "nu"
    "odin"
    "oxc"
    "proto"
    "sql"
    "ssh-config"
    "toml"
    "typst"
    "wit"
    "zig"
  ];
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

          settings = {
            auto_install_extensions = lib.genAttrs extensions (_: true);
            icon_theme = "Zed (Default)";
            load_direnv = "shell_hook";
            restore_on_startup = "launchpad";
            ui_font_size = 16;
            buffer_font_size = 15;
            telemetry = {
              diagnostics = false;
              metrics = false;
              anthropic_retention = false;
            };
            session = {
              trust_all_worktrees = true;
            };
            languages = {
              Nix = {
                language_servers = [
                  "nil"
                  "!nixd"
                ];
              };
            };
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
