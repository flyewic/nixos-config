{ inputs, self, ... }:
let
  palette = inputs.kroma.lib.mkPalette {
    scheme = inputs.kroma.lib.palettes.dark-discord;
    name = "dark-discord";
  };
  zellijTheme = inputs.kroma.lib.targets.mkZellijTheme {
    inherit palette;
    name = "dark-discord";
  };
  # Minimal zellij overrides + kroma theme on top of built-in defaults.
  zellijConfig = ''
    default_mode "locked"
    session_serialization false
    show_startup_tips false
    theme "dark-discord"

    ${zellijTheme}
  '';
in
{
  # Standalone portable Zellij wrapper (`nix run .#zellij` works anywhere).
  # type: zellij :: WrapperModule
  flake.wrappers.zellij =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.modules.default ];
      package = pkgs.zellij;
      flags = {
        "--config" = toString (pkgs.writeText "zellij-config.kdl" zellijConfig);
      };
    };

  den.aspects.zellij = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.zellij ];
      };
  };
}
