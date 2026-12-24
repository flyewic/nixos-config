{ lib, ... }:
{
  den.aspects.btop = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.btop ];
      };

    hjem =
      { options, ... }:
      {
        config = lib.optionalAttrs (options ? kroma) {
          kroma.targets.btop.enable = true;
        };
      };
  };
}
