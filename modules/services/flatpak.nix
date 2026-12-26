{ inputs, ... }:
{
  flake-file.inputs.nix-flatpak.url = "github:gmodena/nix-flatpak/v0.8.0";

  # type: nixos :: NixosModule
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
        packages = [ "org.gtk.Gtk3theme.adw-gtk3-dark" ];
        overrides.settings.global = {
          Context.filesystems = [
            "xdg-config/gtk-3.0:ro"
            "xdg-config/gtk-4.0:ro"
          ];
          # Flatpak strips host VK_DRIVER_FILES / __EGL_VENDOR_LIBRARY_FILENAMES,
          # so pin the sandbox to Mesa + iGPU Vulkan ICD on PRIME offload laptops.
          Environment = lib.mkIf primeOffload {
            VK_DRIVER_FILES = "/usr/lib/x86_64-linux-gnu/GL/vulkan/icd.d/${igpuVkIcd}";
            __EGL_VENDOR_LIBRARY_FILENAMES = "/usr/lib/x86_64-linux-gnu/GL/glvnd/egl_vendor.d/50_mesa.json";
            __GLX_VENDOR_LIBRARY_NAME = "mesa";
          };
        };
        update = {
          onActivation = false;
          auto = {
            enable = true;
            onCalendar = "weekly";
          };
        };
      };
    };
}
