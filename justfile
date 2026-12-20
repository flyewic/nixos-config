# List recipes
default:
    @just --list

# Regenerate flake.nix from flake-file.inputs across modules/
write-flake:
    nix run .#write-flake

# Format the tree with treefmt
fmt:
    nix fmt

# Evaluate every host and build the flake checks
check:
    nix flake check

# Evaluate only, build nothing
eval:
    nix flake check --no-build

# Build the QEMU test VM runner
build-vm:
    nix build .#nixosConfigurations.vm.config.system.build.vm

# Build and boot the QEMU test VM
run-vm: build-vm
    ./result/bin/run-nixos-vm-vm

# Print internal disk by-id paths. Run on the installer; ignore the USB.
by-id:
    ls -l /dev/disk/by-id/ | grep -v -- '-part'

# Print NixOS PRIME bus IDs (decimal) for the GPUs. Run on the hybrid target.
prime-ids:
    #!/usr/bin/env bash
    set -euo pipefail
    lspci -D | while read -r addr rest; do
      case "$rest" in
        *VGA*|*3D*|*Display*) ;;
        *) continue ;;
      esac
      IFS=':.' read -r domain bus device function <<<"$addr"
      printf 'PCI:%d@%d:%d:%d  %s\n' \
        "$((16#$bus))" "$((16#$domain))" "$((16#$device))" "$((16#$function))" "$rest"
    done

# Local switch on the machine you are sitting at (defaults to current host)
switch host="":
    nh os switch . {{ if host != "" { "-H " + host } else { "" } }}

# Remote switch over SSH via nh (no colmena required)
deploy host target:
    nh os switch . -H {{ host }} --target-host {{ target }}

# Fresh install over SSH via nixos-anywhere
install host target:
    nix develop -c nixos-anywhere --flake ".#{{ host }}" "root@{{ target }}"
