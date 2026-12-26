{ lib, ... }:
{
  den.aspects.cli = {
    # type: nixos :: NixosModule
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

    # type: hjem :: HjemModule
    hjem =
      { options, pkgs, ... }:
      {
        config = lib.optionalAttrs (options ? agents) {
          agents.skillPackages = [ pkgs.just ];
        };
      };
  };
}
