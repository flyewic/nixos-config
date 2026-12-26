{ inputs, ... }:
let
  flatpakCfg = (builtins.fromJSON (builtins.readFile ../../config/generated/apps.json)).flatpak;
in
{
  flake-file.inputs.nix-flatpak.url = "github:gmodena/nix-flatpak/v0.8.0";

  den.aspects.flatpak.nixos =
    { config, lib, ... }:
    let
      primeOffload = config.hardware.nvidia.prime.offload.enable or false;
      igpuVkIcd =
        if (config.hardware.nvidia.prime.intelBusId or "") != "" then
          "intel_icd.x86_64.json"
        else
          "radeon_icd.x86_64.json";
    in
    {
      imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

      services.flatpak = {
        enable = true;
        inherit (flatpakCfg) packages update;
        overrides.settings.global = {
          Context.filesystems = flatpakCfg.filesystems;
          # Flatpak strips host VK_DRIVER_FILES / __EGL_VENDOR_LIBRARY_FILENAMES,
          # so pin the sandbox to Mesa + iGPU Vulkan ICD on PRIME offload laptops.
          Environment = lib.mkIf primeOffload {
            VK_DRIVER_FILES = "/usr/share/vulkan/icd.d/${igpuVkIcd}";
            __EGL_VENDOR_LIBRARY_FILENAMES = "/usr/lib/x86_64-linux-gnu/GL/glvnd/egl_vendor.d/50_mesa.json";
            __GLX_VENDOR_LIBRARY_NAME = "mesa";
          };
        };
      };
    };
}
