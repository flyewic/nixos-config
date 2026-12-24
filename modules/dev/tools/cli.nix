{ lib, ... }:
{
  den.aspects.cli = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          erdtree
          ripgrep
          glow
          duf
          just
        ];

        environment.shellAliases = {
          tree = "erd --icons --human --layout inverted --dir-order first --sort name";
        };
      };

    hjem =
      { options, pkgs, ... }:
      {
        config = lib.optionalAttrs (options ? agents) {
          agents.skillPackages = [ pkgs.just ];
        };
      };
  };
}
