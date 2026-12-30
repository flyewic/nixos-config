{
  config,
  den,
  inputs,
  lib,
  self,
  ...
}:
let
  flakeConfig = config;

  # type: mkHjemManifest :: { pkgs: Pkgs, hjemLib: any, name: string, hjemUser: any } -> Derivation
  mkHjemManifest =
    {
      pkgs,
      hjemLib,
      name,
      hjemUser,
    }:
    pkgs.writeText name (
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
in
{
  flake.lib.mkHjemManifest = mkHjemManifest;
  # Config-only Hjem relinker (`malm run relink` / `malm run watch-config`).
  # Aspects register their own reload hooks under `hjemRelink.hooks.<name>` in
  # the `hjem` scope so standalone evaluation never touches `nixosConfigurations`.
  den.default.hjem.options.hjemRelink.hooks = lib.mkOption {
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

  # type: perSystem :: PerSystemFn
  perSystem =
    { system, ... }:
    let
      unfreePkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      hjemLib = import "${inputs.hjem}/lib.nix" {
        inherit lib;
        pkgs = unfreePkgs;
      };
      hjemCli = unfreePkgs.callPackage "${inputs.hjem}/cli/package.nix" { };
      userName = flakeConfig.identity.username;

      # type: mkHjemRelink :: DenHost -> Derivation
      mkHjemRelink =
        host:
        let
          user = host.users.${userName};
          userModule = den.lib.aspects.resolve "hjem" (den.lib.resolveEntity "user" { inherit host user; });
          hostHjemModule = den.lib.aspects.resolve "hjem" (den.lib.resolveEntity "host" { inherit host; });
          hjemEval = lib.evalModules {
            specialArgs = {
              pkgs = unfreePkgs;
              hjem-lib = hjemLib;
            };
            modules = [
              "${inputs.hjem}/modules/common/user.nix"
              {
                _module.args.name = user.userName;
                user = lib.mkDefault user.userName;
                directory = lib.mkDefault "/home/${user.userName}";
                clobberFiles = lib.mkDefault true;
              }
              hostHjemModule
              userModule
            ];
          };
          hjemUser = hjemEval.config;
          failedAssertions = map (x: x.message) (lib.filter (x: !x.assertion) hjemUser.assertions);
          checkedHjemUser =
            if failedAssertions != [ ] then
              throw "Failed Hjem assertions for ${host.name}/${user.userName}:\n${
                lib.concatStringsSep "\n" (map (m: "- ${m}") failedAssertions)
              }"
            else if !hjemUser.enable then
              throw "Hjem is disabled for user '${user.userName}' on host '${host.name}'"
            else
              lib.showWarnings hjemUser.warnings hjemUser;
          hjemPrefix = ".backup-";
          hjemManifest = mkHjemManifest {
            pkgs = unfreePkgs;
            inherit hjemLib;
            name = "manifest-${checkedHjemUser.user}.json";
            hjemUser = checkedHjemUser;
          };

          hooks = checkedHjemUser.hjemRelink.hooks;
          hookList = lib.mapAttrsToList (name: h: {
            inherit name;
            inherit (h) patterns command;
          }) hooks;
          relinkConfig = unfreePkgs.writeText "hjem-relink-config-${checkedHjemUser.user}.json" (
            builtins.toJSON {
              user = checkedHjemUser.user;
              manifest = "${hjemManifest}";
              hjemCli = lib.getExe hjemCli;
              inherit hjemPrefix;
              hooks = hookList;
            }
          );
        in
        unfreePkgs.writeShellApplication {
          name = "hjem-relink";
          runtimeInputs = [
            unfreePkgs.bash
            unfreePkgs.bun
            unfreePkgs.systemd
            unfreePkgs.procps
          ];
          text = ''
            # manifest: ${hjemManifest}
            exec bun run ${self}/tools/src/hjem-relink.ts --config ${relinkConfig} "$@"
          '';
        };

      hosts = flakeConfig.den.hosts.${system} or { };
      # type: hasHjemUser :: DenHost -> bool
      hasHjemUser =
        host: (host.users ? ${userName}) && lib.elem "hjem" (host.users.${userName}.classes or [ ]);
      byCanonical = lib.concatMapAttrs (
        name: host:
        lib.optionalAttrs (hasHjemUser host) {
          "hjem-relink-${name}" = mkHjemRelink host;
        }
      ) hosts;
      byAlias = lib.concatMapAttrs (
        name: host:
        lib.optionalAttrs ((hasHjemUser host) && flakeConfig.flake.lib.Host.hasAlias name host) {
          "hjem-relink-${host.hostName}" = byCanonical."hjem-relink-${name}";
        }
      ) hosts;
    in
    {
      packages = byCanonical // byAlias;
    };
}
