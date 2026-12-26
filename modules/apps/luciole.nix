{ lib, ... }:
{
  # Native Wayland file manager from the Noctalia team.
  den.aspects.luciole = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.luciole ];
        services.gvfs.enable = true;
        xdg.portal.extraPortals = [ pkgs.luciole ];
      };

    # type: hjem :: HjemModule
    hjem =
      { options, ... }:
      {
        config = lib.optionalAttrs (options ? kroma) {
          kroma.targets.luciole.enable = true;
        };
      };
  };
}
