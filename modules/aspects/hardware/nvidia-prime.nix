{ den, ... }:
{
  # Hybrid laptop: include the NVIDIA driver, then PRIME offload.
  # The integrated GPU drives the session. `nvidia-offload` runs one program
  # on the NVIDIA GPU. Offload stays disabled until the host sets nvidiaBusId
  # and exactly one of intelBusId or amdgpuBusId.
  den.aspects."nvidia-prime" = {
    includes = [ den.aspects.nvidia ];

    nixos =
      { config, lib, ... }:
      let
        prime = config.hardware.nvidia.prime;
        ready = prime.nvidiaBusId != "" && (prime.intelBusId != "" || prime.amdgpuBusId != "");
      in
      {
        hardware.nvidia.prime.offload = {
          enable = ready;
          enableOffloadCmd = ready;
        };
        # Keep fine-grained D3cold PM off: it races with early boot/backlight probes
        # on hybrid nvidia-open laptops and can hang boot.
        hardware.nvidia.powerManagement.finegrained = false;
        # On PRIME offload laptops the internal panel is driven by the iGPU
        # (intel_backlight / amdgpu_bl), not nvidia_0.
        systemd.services."systemd-backlight@backlight:nvidia_0".enable = lib.mkIf ready false;
      };
  };
}
