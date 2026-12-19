{ lib, ... }:
{
  den.aspects.umbriel = {
    nixos =
      { config, ... }:
      {
        programs.umbriel.enable = true;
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
              xdg.config.files."umbriel/config.toml".text = config.splice.renderFileWith {
                keyboardVariant =
                  if host.keyboard.variant != "" then ''variant = "${host.keyboard.variant}"'' else null;
              } ./umbriel/config.toml;
            };
        }
      )
    ];
  };
}
