{ ... }:
{
  den.aspects.cli.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        erdtree
        ripgrep
        glow
        duf
        glances
        just
      ];

      environment.shellAliases = {
        tree = "erd --icons --human --layout inverted --dir-order first --sort name";
      };
    };
}
