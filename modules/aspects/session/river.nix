{ lib, ... }:
{
  den.aspects.river = {
    nixos =
      { config, ... }:
      {
        programs.river-classic.enable = true;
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
            { config, pkgs, ... }:
            {
              xdg.config.files."river/init".source = pkgs.writeScript "river-init" (
                config.splice.renderFileWith {
                  riverLayoutArgs =
                    if host.keyboard.variant != "" then
                      "-variant ${host.keyboard.variant} ${host.keyboard.layout}"
                    else
                      host.keyboard.layout;
                } ./river/init
              );
            };
        }
      )
    ];
  };
}
