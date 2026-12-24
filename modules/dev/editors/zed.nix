{ ... }:
let
  extensions = [
    "html"
    "luau"
    "nix"
    "toml"
  ];
in
{
  den.aspects.zed = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          luau-lsp
        ];
      };

    hjem =
      { lib, pkgs, ... }:
      {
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
            lsp = {
              luau-lsp = {
                settings = {
                  binary = {
                    path = lib.getExe pkgs.luau-lsp;
                  };
                };
              };
            };
          };
        };
      };
  };
}
