{
  config,
  inputs,
  lib,
  ...
}:
let
  flakeConfig = config;
in
{
  # Config-only Hjem relinker (`malm run relink` / `malm run watch-config`).
  # Aspects register their own reload hooks under `hjemRelink.hooks.<name>` so
  # `core/` stays agnostic of compositors and desktop shells.
  den.default.nixos =
    { config, pkgs, ... }:
    let
      osConfig = config;
      user = flakeConfig.identity.username;
      canHjemRelink =
        (osConfig ? hjem)
        && osConfig.hjem.linker != null
        && osConfig.hjem.linker == osConfig.hjem.cli.package
        && (osConfig.hjem.users ? ${user})
        && osConfig.hjem.users.${user}.enable;
      hjemUser = osConfig.hjem.users.${user};
      hjemLib = import "${inputs.hjem}/lib.nix" { inherit lib pkgs; };
      hjemPrefix =
        if builtins.isAttrs osConfig.hjem.linkerOptions && osConfig.hjem.linkerOptions ? prefix then
          osConfig.hjem.linkerOptions.prefix
        else
          ".backup-";
      hjemManifest = pkgs.writeText "manifest-${hjemUser.user}.json" (
        builtins.toJSON {
          version = 3;
          files =
            lib.concatMap
              (filesAttr: map hjemLib.fileToJson (lib.filter (x: x.enable) (builtins.attrValues filesAttr)))
              [
                hjemUser.files
                hjemUser.xdg.cache.files
                hjemUser.xdg.config.files
                hjemUser.xdg.data.files
                hjemUser.xdg.state.files
              ];
        }
      );

      hooks = osConfig.hjemRelink.hooks;
      hookNames = lib.attrNames hooks;
      hookVar = name: "reload_${lib.replaceStrings [ "-" "." ] [ "_" "_" ] name}";
      initHookVars = lib.concatMapStringsSep "\n" (name: "${hookVar name}=0") hookNames;
      forceHookVars =
        if hookNames == [ ] then
          "  :"
        else
          lib.concatMapStringsSep "\n" (name: "  ${hookVar name}=1") hookNames;
      matchHookCases = lib.concatMapStringsSep "\n" (
        name: "      ${lib.concatStringsSep "|" hooks.${name}.patterns}) ${hookVar name}=1 ;;"
      ) hookNames;
      runHooks = lib.concatMapStringsSep "\n\n" (name: ''
        if [ "''${${hookVar name}}" -eq 1 ]; then
        ${hooks.${name}.command}
        fi
      '') hookNames;

      hjemRelink = pkgs.writeShellApplication {
        name = "hjem-relink";
        runtimeInputs = [
          osConfig.systemd.package
          pkgs.coreutils
          pkgs.gnused
          pkgs.jq
          pkgs.procps
        ];
        text =
          lib.replaceStrings
            [
              "@user@"
              "@manifest@"
              "@hjemCli@"
              "@hjemPrefix@"
              "@initHookVars@"
              "@forceHookVars@"
              "@matchHookCases@"
              "@runHooks@"
            ]
            [
              hjemUser.user
              "${hjemManifest}"
              (lib.getExe osConfig.hjem.cli.package)
              (lib.escapeShellArg hjemPrefix)
              initHookVars
              forceHookVars
              matchHookCases
              runHooks
            ]
            (builtins.readFile ./_hjem-relink.sh);
      };
    in
    {
      options.hjemRelink.hooks = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              patterns = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                description = "Shell case patterns matched against changed Hjem target paths.";
              };
              command = lib.mkOption {
                type = lib.types.lines;
                description = "Shell snippet executed when any pattern matches or on --reload.";
              };
            };
          }
        );
        default = { };
        description = "Post-relink reload hooks registered by desktop and app aspects.";
      };

      config.system.build.hjemRelink = lib.mkIf canHjemRelink hjemRelink;
    };
}
