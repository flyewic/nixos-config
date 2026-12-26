{ lib, ... }:
{
  den.aspects.btop = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.btop ];
      };

    # type: hjem :: HjemModule
    hjem =
      { options, ... }:
      {
        config = lib.optionalAttrs (options ? kroma) {
          kroma.targets.btop.enable = true;
        };
      };
  };
}
