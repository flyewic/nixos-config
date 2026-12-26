{ lib, ... }:
{
  # type: nixos :: NixosModule
  den.aspects.nvidia.nixos =
    { config, ... }:
    {
      nixpkgs.config.allowUnfree = true;
      hardware.graphics.enable = true;
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.nvidia = {
        open = true;
        modesetting.enable = true;
        powerManagement.enable = true;
        nvidiaSettings = false;
        package = config.boot.kernelPackages.nvidiaPackages.stable;
      };

      # Dedicated NVIDIA Wayland session env vars (skipped on PRIME offload
      # laptops where the iGPU drives the compositor).
      environment.sessionVariables = lib.mkIf (!(config.hardware.nvidia.prime.offload.enable or false)) {
        LIBVA_DRIVER_NAME = "nvidia";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
        NVD_BACKEND = "direct";
      };
    };
}
