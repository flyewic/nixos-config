{ lib, ... }:
{
  den.aspects.niri = {
    nixos =
      { config, ... }:
      {
        programs.niri.enable = true;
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
              xdg.config.files."niri/config.kdl".text = config.splice.renderFileWith {
                niriModKey = if host.niri.modKey != null then ''mod-key "${host.niri.modKey}"'' else null;
                niriCursorPlane = if host.niri.disableCursorPlane then "disable-cursor-plane" else null;
              } ./niri/config.kdl;
            };
        }
      )
    ];
  };
}
