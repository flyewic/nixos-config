{ ... }:
{
  # Laptop power management: power-profiles-daemon, Intel thermald, PCIe/Wi-Fi/NVMe
  # power saving, and automatic low-battery power-saver fallback. Included by
  # preset-laptop (covers both laptop and laptop-nvidia).
  # type: nixos :: NixosModule
  den.aspects.power.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.powerProfileSync;
      lowBatteryThreshold = 10;
      stateFile = "/run/power-profile-sync/prev-profile";
      kanshiStateFile = "/run/power-profile-sync/prev-kanshi-profile";

      kanshiHelpers = lib.optionalString (cfg.lowBatteryKanshiProfile != null) ''
        run_kanshictl() {
          sock="$1"
          shift
          uid="$(${pkgs.coreutils}/bin/stat -c '%u' "$sock")"
          gid="$(${pkgs.coreutils}/bin/stat -c '%g' "$sock")"
          runtime_dir="/run/user/$uid"
          wayland_display="''${sock##*/fr.emersion.kanshi.}"
          ${pkgs.util-linux}/bin/setpriv --reuid="$uid" --regid="$gid" --clear-groups \
            ${pkgs.coreutils}/bin/env \
            XDG_RUNTIME_DIR="$runtime_dir" \
            WAYLAND_DISPLAY="$wayland_display" \
            ${pkgs.kanshi}/bin/kanshictl "$@"
        }

        get_kanshi_profile() {
          sock="$1"
          status_out="$(run_kanshictl "$sock" status 2>/dev/null)" || return 1
          while IFS= read -r line; do
            case "$line" in
              "Current profile: "*)
                printf '%s\n' "''${line#Current profile: }"
                return 0
                ;;
            esac
          done <<< "$status_out"
          return 1
        }

        apply_low_battery_kanshi() {
          [ ! -e "${kanshiStateFile}" ] || return 0
          for sock in /run/user/*/fr.emersion.kanshi.*; do
            [ -S "$sock" ] || continue
            current_kanshi="$(get_kanshi_profile "$sock")" || continue
            if [ -z "$current_kanshi" ] || [ "$current_kanshi" = "(none)" ]; then
              continue
            fi
            if [ "$current_kanshi" = ${lib.escapeShellArg cfg.lowBatteryKanshiProfile} ]; then
              printf '%s\n' "$current_kanshi" > "${kanshiStateFile}"
              return 0
            fi
            if run_kanshictl "$sock" switch ${lib.escapeShellArg cfg.lowBatteryKanshiProfile} 2>/dev/null; then
              printf '%s\n' "$current_kanshi" > "${kanshiStateFile}"
              return 0
            fi
          done
          return 0
        }

        restore_kanshi_profile() {
          [ -r "${kanshiStateFile}" ] || return 0
          prev_kanshi="$(cat "${kanshiStateFile}")"
          rm -f "${kanshiStateFile}"
          if [ -z "$prev_kanshi" ] || [ "$prev_kanshi" = "(none)" ]; then
            return 0
          fi
          for sock in /run/user/*/fr.emersion.kanshi.*; do
            [ -S "$sock" ] || continue
            current_kanshi="$(get_kanshi_profile "$sock")" || continue
            if [ "$current_kanshi" != "$prev_kanshi" ]; then
              run_kanshictl "$sock" switch "$prev_kanshi" 2>/dev/null || true
            fi
            return 0
          done
          return 0
        }
      '';

      syncPowerProfile = pkgs.writeShellScript "power-profile-sync" ''
        set -eu
        ${kanshiHelpers}
        on_ac=0
        for ps in /sys/class/power_supply/*; do
          [ -r "$ps/type" ] && [ -r "$ps/online" ] || continue
          if [ "$(cat "$ps/type")" = "Mains" ] && [ "$(cat "$ps/online")" = "1" ]; then
            on_ac=1
            break
          fi
        done

        # Find highest charge among system batteries (skipping peripheral device batteries).
        has_battery=0
        max_capacity=0
        for ps in /sys/class/power_supply/*; do
          [ -r "$ps/type" ] && [ -r "$ps/capacity" ] || continue
          [ "$(cat "$ps/type")" = "Battery" ] || continue
          if [ -r "$ps/scope" ] && [ "$(cat "$ps/scope")" = "Device" ]; then
            continue
          fi
          cap="$(cat "$ps/capacity")"
          case "$cap" in
            ""|*[!0-9]*) continue ;;
          esac
          has_battery=1
          if [ "$cap" -gt "$max_capacity" ]; then
            max_capacity="$cap"
          fi
        done

        if [ "$on_ac" = "1" ]; then
          if [ -r "${stateFile}" ]; then
            prev_profile="$(cat "${stateFile}")"
            rm -f "${stateFile}"
            ${pkgs.power-profiles-daemon}/bin/powerprofilesctl set "''${prev_profile:-balanced}" || true
            if ${pkgs.systemd}/bin/systemctl is-active --quiet scx_loader.service; then
              ${config.services.scx-loader.package}/bin/scxctl switch --mode auto || true
            fi
          fi
          ${lib.optionalString (cfg.lowBatteryKanshiProfile != null) "restore_kanshi_profile"}
          ${pkgs.procps}/bin/sysctl -q -w vm.dirty_writeback_centisecs=1500 || true
        else
          ${pkgs.procps}/bin/sysctl -q -w vm.dirty_writeback_centisecs=6000 || true
          if [ "$has_battery" = "1" ] && [ "$max_capacity" -le ${toString lowBatteryThreshold} ]; then
            if [ ! -e "${stateFile}" ]; then
              current_profile="$(${pkgs.power-profiles-daemon}/bin/powerprofilesctl get 2>/dev/null || echo balanced)"
              printf '%s\n' "$current_profile" > "${stateFile}"
              ${pkgs.power-profiles-daemon}/bin/powerprofilesctl set power-saver || true
              if ${pkgs.systemd}/bin/systemctl is-active --quiet scx_loader.service; then
                ${config.services.scx-loader.package}/bin/scxctl switch --mode powersave || true
              fi
            fi
            ${lib.optionalString (cfg.lowBatteryKanshiProfile != null) "apply_low_battery_kanshi"}
          else
            if [ -r "${stateFile}" ]; then
              prev_profile="$(cat "${stateFile}")"
              rm -f "${stateFile}"
              ${pkgs.power-profiles-daemon}/bin/powerprofilesctl set "''${prev_profile:-balanced}" || true
              if ${pkgs.systemd}/bin/systemctl is-active --quiet scx_loader.service; then
                ${config.services.scx-loader.package}/bin/scxctl switch --mode auto || true
              fi
            fi
            ${lib.optionalString (cfg.lowBatteryKanshiProfile != null) "restore_kanshi_profile"}
          fi
        fi
      '';
    in
    {
      options.services.powerProfileSync.lowBatteryKanshiProfile = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional kanshi profile to switch to when entering low-battery mode, restoring the previous profile when leaving.";
      };

      config = {
        services.power-profiles-daemon.enable = true;
        services.thermald.enable = lib.mkDefault config.hardware.cpu.intel.updateMicrocode;

        # Deeper PCIe link sleep and disable NMI watchdog timer wakeups.
        boot.kernelParams = [
          "pcie_aspm.policy=powersupersave"
          "nmi_watchdog=0"
        ];

        # Enable Intel Wi-Fi power saving (no-op on non-iwlwifi hardware).
        boot.extraModprobeConfig = ''
          options iwlwifi power_save=1
          options iwlmvm power_scheme=3
        '';

        boot.kernel.sysctl = {
          "vm.dirty_writeback_centisecs" = 1500;
        };

        services.udev.extraRules = ''
          # Allow NVMe controllers (PCI class 0x010802) to enter runtime suspend.
          ACTION=="add|bind", SUBSYSTEM=="pci", ATTR{class}=="0x010802", ATTR{power/control}="auto"

          # Sync power state on AC plug/unplug (battery level is polled by the timer).
          ACTION=="change", SUBSYSTEM=="power_supply", ATTR{type}=="Mains", \
            RUN+="${pkgs.systemd}/bin/systemctl start --no-block power-profile-sync.service"
        '';

        systemd.services.power-profile-sync = {
          description = "Sync power-profiles-daemon, scx_lavd, and kanshi mode with AC/low-battery state";
          unitConfig.StartLimitIntervalSec = 0;
          after = [
            "power-profiles-daemon.service"
            "scx_loader.service"
          ];
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            Type = "oneshot";
            RuntimeDirectory = "power-profile-sync";
            RuntimeDirectoryPreserve = "yes";
            ExecStart = syncPowerProfile;
          };
        };

        # Fallback poll for ACPI firmwares that do not emit udev events on every 1% drop.
        systemd.timers.power-profile-sync = {
          description = "Periodically check battery level for low-battery power-saver fallback";
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnBootSec = "2min";
            OnUnitActiveSec = "2min";
            AccuracySec = "30s";
          };
        };
      };
    };
}
