{ den, ... }:
{
  # Hybrid laptop: include the NVIDIA driver, then PRIME offload.
  # The integrated GPU drives the session. `nvidia-offload` runs one program
  # on the NVIDIA GPU. Offload stays disabled until the host sets nvidiaBusId
  # and exactly one of intelBusId or amdgpuBusId.
  den.aspects."nvidia-prime" = {
    includes = [ den.aspects.nvidia ];

    # type: nixos :: NixosModule
    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        prime = config.hardware.nvidia.prime;
        hasIntel = prime.intelBusId != "";
        hasAmd = prime.amdgpuBusId != "";
        ready = prime.nvidiaBusId != "" && (hasIntel || hasAmd);
        igpuVkPrefix = if hasIntel then "intel_icd" else "radeon_icd";
        enable32 = config.hardware.graphics.enable32Bit;
        vkDriverFiles =
          "/run/opengl-driver/share/vulkan/icd.d/${igpuVkPrefix}.x86_64.json"
          + lib.optionalString enable32 ":/run/opengl-driver-32/share/vulkan/icd.d/${igpuVkPrefix}.i686.json";
        eglVendorFiles =
          "/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json"
          + lib.optionalString enable32 ":/run/opengl-driver-32/share/glvnd/egl_vendor.d/50_mesa.json";
      in
      {
        hardware.nvidia.prime.offload = {
          enable = ready;
          # Replaced below so nvidia-offload unsets the session iGPU ICD pins.
          enableOffloadCmd = false;
        };
        hardware.nvidia.powerManagement.finegrained = ready;
        hardware.graphics.extraPackages = lib.mkIf (ready && hasIntel) [ pkgs.intel-media-driver ];

        # Pin Vulkan, EGL, and GLX to the iGPU by default so GPU-accelerated
        # apps don't wake the RTD3-suspended dGPU on startup and teardown.
        environment.sessionVariables = lib.mkIf ready (
          {
            VK_DRIVER_FILES = vkDriverFiles;
            __EGL_VENDOR_LIBRARY_FILENAMES = eglVendorFiles;
            __GLX_VENDOR_LIBRARY_NAME = "mesa";
          }
          // lib.optionalAttrs hasIntel {
            LIBVA_DRIVER_NAME = "iHD";
          }
        );

        environment.systemPackages = lib.mkIf ready [
          (pkgs.writeShellScriptBin "nvidia-offload" ''
            unset VK_DRIVER_FILES
            unset VK_ICD_FILENAMES
            unset __EGL_VENDOR_LIBRARY_FILENAMES
            unset LIBVA_DRIVER_NAME
            export __NV_PRIME_RENDER_OFFLOAD=1
            export __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0
            export __GLX_VENDOR_LIBRARY_NAME=nvidia
            export __VK_LAYER_NV_optimus=NVIDIA_only
            exec "$@"
          '')
        ];

        # On PRIME offload laptops the internal panel is driven by the iGPU
        # (intel_backlight / amdgpu_bl), not nvidia_0.
        systemd.services."systemd-backlight@backlight:nvidia_0".enable = lib.mkIf ready false;

        # Probe the iGPU in initrd so it claims card0 / eDP-1 deterministically
        # instead of racing with `nvidia` and flipping between eDP-1 and eDP-2.
        boot.initrd.kernelModules = lib.mkIf ready (
          lib.optional hasIntel "i915" ++ lib.optional hasAmd "amdgpu"
        );

        # NixOS's open-kernel nvidia module adds `nvidia_uvm` to
        # boot.kernelModules, blocking systemd-modules-load (and the whole
        # firewall -> NetworkManager -> greetd critical chain) for ~1.8s while
        # the dGPU initializes. On PRIME offload laptops the iGPU drives the
        # display, so load `nvidia_uvm` asynchronously once udev loads `nvidia`.
        environment.etc."modules-load.d/nixos.conf".source = lib.mkIf ready (
          lib.mkForce (
            pkgs.writeText "nixos.conf" (
              lib.concatStringsSep "\n" (builtins.filter (m: m != "nvidia_uvm") config.boot.kernelModules) + "\n"
            )
          )
        );
        services.udev.extraRules = lib.mkIf ready ''
          ACTION=="add", SUBSYSTEM=="module", KERNEL=="nvidia", RUN+="${pkgs.kmod}/bin/modprobe -b nvidia_uvm"
        '';
      };
  };
}
