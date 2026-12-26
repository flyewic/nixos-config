{ config, self, ... }:
{
  # type: perSystem :: PerSystemFn
  perSystem =
    {
      lib,
      pkgs,
      system,
      ...
    }:
    let
      canonicalNames = builtins.attrNames (config.den.hosts.${system} or { });
      hostsForSystem = lib.filterAttrs (
        name: cfg: builtins.elem name canonicalNames && cfg.pkgs.stdenv.hostPlatform.system == system
      ) self.nixosConfigurations;
    in
    {
      # Force the full module system (including assertions) to evaluate without
      # building a host. Using `system.build.toplevel` skips evaluating QEMU VM
      # machinery for bare-metal hosts. The string context is discarded so this
      # check does not gain the system as a build input.
      checks = builtins.mapAttrs (
        name: cfg:
        pkgs.runCommandLocal "nixos-eval-${name}" { } ''
          echo ${builtins.unsafeDiscardStringContext cfg.config.system.build.toplevel.drvPath} > $out
        ''
      ) hostsForSystem;
    };
}
