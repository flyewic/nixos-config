{ self, ... }:
let
  # Minimal zellij overrides on top of the built-in defaults.
  zellijConfig = ''
    default_mode "locked"
    session_serialization false
    show_startup_tips false
  '';
in
{
  # Standalone portable Zellij wrapper (`nix run .#zellij` works anywhere).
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
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.zellij ];
      };
  };
}
