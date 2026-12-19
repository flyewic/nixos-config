{ lib, ... }:
{
  den.aspects.hyprland = {
    nixos =
      { config, ... }:
      {
        programs.hyprland = {
          enable = true;
          # start-hyprland routes the session through UWSM. Without this the
          # uwsm systemd units are absent and the session exits immediately.
          withUWSM = true;
        };
        security.pam.services.hyprlock = { };
        environment.sessionVariables =
          lib.mkIf
            (
              lib.elem "nvidia" config.services.xserver.videoDrivers
              && !(config.hardware.nvidia.prime.offload.enable or false)
            )
            {
              LIBVA_DRIVER_NAME = "nvidia";
              __GLX_VENDOR_LIBRARY_NAME = "nvidia";
              NVD_BACKEND = "direct";
            };
      };

    includes = [
      (
        { host, user, ... }:
        {
          hjem =
            { config, ... }:
            {
              xdg.config.files."hypr/hyprland.lua".text = config.splice.renderFileWith {
                hyprlandMonitor = host.hyprland.monitor;
              } ./hyprland/config.lua;
            };
        }
      )
    ];
  };
}
