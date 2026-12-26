{ lib, ... }:
{
  den.aspects.micro = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.micro ];
      };

    # type: hjem :: HjemModule
    hjem =
      { options, ... }:
      {
        config = lib.optionalAttrs (options ? kroma) {
          kroma.targets.micro.enable = true;
        };
      };
  };
}
