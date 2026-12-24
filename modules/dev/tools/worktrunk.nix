{ lib, ... }:
{
  den.aspects.worktrunk = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          worktrunk
          delta
          cargo-cache
        ];
      };

    hjem =
      { options, pkgs, ... }:
      {
        config = {
          xdg.config.files."worktrunk/config.toml".source = ./worktrunk/config.toml;
        }
        // lib.optionalAttrs (options ? agents) {
          agents.skillPackages = [ pkgs.worktrunk ];
        };
      };
  };
}
