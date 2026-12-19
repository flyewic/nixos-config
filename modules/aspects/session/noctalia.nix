{ ... }:
{
  den.aspects.noctalia.nixos =
    { pkgs, ... }:
    {
      services.upower.enable = true;
      xdg.sounds.enable = true;
      environment.systemPackages = [ pkgs.noctalia ];

      systemd.user.services.noctalia = {
        description = "Noctalia Wayland Shell";
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        # Expose system binaries so Noctalia plugins and launcher actions find them.
        path = [ "/run/current-system/sw" ];
        serviceConfig = {
          ExecStart = "${pkgs.noctalia}/bin/noctalia";
          Restart = "on-failure";
          RestartSec = 3;
        };
      };
    };
}
