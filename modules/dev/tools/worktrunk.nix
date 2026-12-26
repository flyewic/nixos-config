{ lib, ... }:
{
  den.aspects.worktrunk = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          worktrunk
          delta
          cargo-cache
        ];
      };

    # type: hjem :: HjemModule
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
