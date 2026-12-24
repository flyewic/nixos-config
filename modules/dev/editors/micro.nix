{ lib, ... }:
{
  den.aspects.micro = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.micro ];
      };

    hjem =
      { options, ... }:
      {
        config = lib.optionalAttrs (options ? kroma) {
          kroma.targets.micro.enable = true;
        };
      };
  };
}
