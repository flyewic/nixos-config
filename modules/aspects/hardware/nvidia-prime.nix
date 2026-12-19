{ den, ... }:
{
  # Hybrid laptop: include the NVIDIA driver, then PRIME offload.
  # The integrated GPU drives the session. `nvidia-offload` runs one program
  # on the NVIDIA GPU. Offload stays disabled until the host sets nvidiaBusId
  # and exactly one of intelBusId or amdgpuBusId.
  den.aspects."nvidia-prime" = {
    includes = [ den.aspects.nvidia ];

    nixos =
      { config, ... }:
      let
        prime = config.hardware.nvidia.prime;
        ready = prime.nvidiaBusId != "" && (prime.intelBusId != "" || prime.amdgpuBusId != "");
      in
      {
        hardware.nvidia.prime.offload = {
          enable = ready;
          enableOffloadCmd = ready;
        };
        hardware.nvidia.powerManagement.finegrained = ready;
      };
  };
}
