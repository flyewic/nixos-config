{ ... }:
{
  # sched_ext BPF CPU scheduler via scx_loader (requires linuxPackages_latest).
  # scx_lavd targets low-latency interactive desktops, gaming, and power-aware
  # laptop scheduling. Excluded from `vm` and `server`.
  den.aspects.scx.nixos = {
    services.scx-loader = {
      enable = true;
      config = {
        default_sched = "scx_lavd";
        default_mode = "Auto";
      };
    };
  };
}
