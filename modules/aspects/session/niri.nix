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

    hjem.splice.xdgConfigFiles."niri/config.kdl" = ./niri/config.kdl;
  };
}
