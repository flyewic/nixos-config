{ ... }:
{
  # Native Wayland file manager from the Noctalia team.
  den.aspects.luciole.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.luciole ];
      services.gvfs.enable = true;
      xdg.portal.extraPortals = [ pkgs.luciole ];
    };
}
