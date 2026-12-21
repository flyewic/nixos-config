{ config, lib, ... }:
let
  user = config.identity.username;
in
{
  den.aspects.umbriel = {
    nixos =
      { config, pkgs, ... }:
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

        # Live-reload Umbriel whenever its config or kroma theme changes on `nh os switch`.
        systemd.user.services.umbriel-reload =
          let
            xdgFiles = config.hjem.users.${user}.xdg.config.files;
          in
          {
            description = "Reload Umbriel config after NixOS switch";
            after = [ "umbriel-session.target" ];
            wantedBy = [ "umbriel-session.target" ];
            reloadTriggers = lib.concatMap (f: lib.optional (xdgFiles ? ${f}) xdgFiles.${f}.source) [
              "umbriel/config.toml"
              "umbriel/kroma.toml"
              "umbriel/chord.toml"
            ];
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
              ExecStart = "${pkgs.coreutils}/bin/true";
              ExecReload = "-${config.programs.umbriel.package}/bin/umbriel msg config-reload";
            };
          };
      };

    hjem = {
      chord.targets.umbriel.enable = true;
      splice.xdgConfigFiles."umbriel/config.toml" = ./umbriel/config.toml;
    };
  };
}
