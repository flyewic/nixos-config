# Behavioral unit tests, Hjem manifest parity checks, and rendered config validation.
{
  config,
  inputs,
  lib,
  self,
  ...
}:
let
  flakeConfig = config;
  userName = flakeConfig.identity.username;
in
{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    let
      canonicalHosts = builtins.attrNames (flakeConfig.den.hosts.${system} or { });
      hostCfgs = lib.genAttrs canonicalHosts (name: self.nixosConfigurations.${name}.config);
      hjemHosts = lib.filter (
        name: (hostCfgs.${name}.hjem.users ? ${userName}) && (config.packages ? "hjem-relink-${name}")
      ) canonicalHosts;
      hjemLib = import "${inputs.hjem}/lib.nix" { inherit lib pkgs; };

      mkOsHjemManifest =
        name:
        let
          hjemUser = hostCfgs.${name}.hjem.users.${userName};
        in
        pkgs.writeText "os-manifest-${name}.json" (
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

      # Pure NixOS/Hjem behavioral unit tests evaluated via `lib.runTests`.
      unitTests = {
        # --- Host isolation invariants ---
        testDesktopHasNvidiaAndSteam = {
          expr = {
            nvidia = lib.elem "nvidia" hostCfgs.desktop.services.xserver.videoDrivers;
            steam = hostCfgs.desktop.programs.steam.enable;
            laptop = hostCfgs.desktop.services.power-profiles-daemon.enable;
          };
          expected = {
            nvidia = true;
            steam = true;
            laptop = false;
          };
        };

        testPlainLaptopHasNoNvidiaOrSteam = {
          expr = {
            nvidia = lib.elem "nvidia" hostCfgs.laptop.services.xserver.videoDrivers;
            steam = hostCfgs.laptop.programs.steam.enable;
            laptop = hostCfgs.laptop.services.power-profiles-daemon.enable;
          };
          expected = {
            nvidia = false;
            steam = false;
            laptop = true;
          };
        };

        testLaptopNvidiaHasPrimeOffloadAndBusIds = {
          expr = {
            nvidia = lib.elem "nvidia" hostCfgs.laptop-nvidia.services.xserver.videoDrivers;
            primeOffload = hostCfgs.laptop-nvidia.hardware.nvidia.prime.offload.enable;
            hasNvidiaBus = hostCfgs.laptop-nvidia.hardware.nvidia.prime.nvidiaBusId != "";
            hasIntelBus = hostCfgs.laptop-nvidia.hardware.nvidia.prime.intelBusId != "";
            steam = hostCfgs.laptop-nvidia.programs.steam.enable;
          };
          expected = {
            nvidia = true;
            primeOffload = true;
            hasNvidiaBus = true;
            hasIntelBus = true;
            steam = false;
          };
        };

        testVmHasQemuGuestAndNoNvidiaOrSteam = {
          expr = {
            qemu = hostCfgs.vm.services.qemuGuest.enable;
            nvidia = lib.elem "nvidia" hostCfgs.vm.services.xserver.videoDrivers;
            steam = hostCfgs.vm.programs.steam.enable;
          };
          expected = {
            qemu = true;
            nvidia = false;
            steam = false;
          };
        };

        # --- Determinate Nix invariants ---
        testAllHostsUseDeterminateNix = {
          expr = lib.all (
            name:
            let
              cfg = hostCfgs.${name};
            in
            cfg.determinate.enable
            && !cfg.nix.channel.enable
            && cfg.nix.registry.nixpkgs.flake == inputs.nixpkgs
            && !(lib.elem "https://install.determinate.systems" (cfg.nix.settings.extra-substituters or [ ]))
          ) canonicalHosts;
          expected = true;
        };

        # --- Hjem & theming invariants ---
        testAllHostsEnableHjemWithoutDuplicateAdwGtk3 = {
          expr = lib.all (
            name:
            let
              cfg = hostCfgs.${name};
              hjemUser = cfg.hjem.users.${userName};
              pkgNames = map (p: p.pname or p.name or "") hjemUser.packages;
            in
            cfg.hjem.clobberByDefault && hjemUser.enable && !(lib.elem "adw-gtk3" pkgNames)
          ) hjemHosts;
          expected = true;
        };

        # --- Keymap & compositor invariants ---
        testModKeyMatchesHostType = {
          expr = {
            desktopNixos = hostCfgs.desktop.chord.modKey;
            desktopHjem = hostCfgs.desktop.hjem.users.${userName}.chord.modKey;
            laptopNvidiaNixos = hostCfgs.laptop-nvidia.chord.modKey;
            laptopNvidiaHjem = hostCfgs.laptop-nvidia.hjem.users.${userName}.chord.modKey;
            vmNixos = hostCfgs.vm.chord.modKey;
            vmHjem = hostCfgs.vm.hjem.users.${userName}.chord.modKey;
          };
          expected = {
            desktopNixos = "super";
            desktopHjem = "super";
            laptopNvidiaNixos = "super";
            laptopNvidiaHjem = "super";
            vmNixos = "alt";
            vmHjem = "alt";
          };
        };

        # --- Zed LSP invariants ---
        testZedUsesTixLsp = {
          expr =
            let
              zedSettings = hostCfgs.laptop-nvidia.hjem.users.${userName}.rum.programs.zed.settings;
            in
            {
              langServers = zedSettings.languages.Nix.language_servers;
              nilArgs = zedSettings.lsp.nil.binary.arguments;
            };
          expected = {
            langServers = [
              "nil"
              "!nixd"
            ];
            nilArgs = [ "lsp" ];
          };
        };

        # --- Rendered compositor, kanshi, and reload hook invariants ---
        testLaptopNvidiaKanshiAndHooks = {
          expr =
            let
              hjemUser = hostCfgs.laptop-nvidia.hjem.users.${userName};
              kanshiCfg = hjemUser.xdg.config.files."kanshi/config".text;
              hooks = builtins.attrNames hjemUser.hjemRelink.hooks;
            in
            {
              has165hz = lib.hasInfix "mode 3072x1920@165.002Hz" kanshiCfg;
              has60hz = lib.hasInfix "mode 3072x1920@60.001Hz" kanshiCfg;
              hasScale = lib.hasInfix "scale 1.5" kanshiCfg;
              hasAdaptiveSync = lib.hasInfix "adaptive_sync on" kanshiCfg;
              hasUmbrielHook = lib.elem "umbriel" hooks;
              hasNoctaliaHook = lib.elem "noctalia" hooks;
              hasKanshiHook = lib.elem "kanshi" hooks;
            };
          expected = {
            has165hz = true;
            has60hz = true;
            hasScale = true;
            hasAdaptiveSync = true;
            hasUmbrielHook = true;
            hasNoctaliaHook = true;
            hasKanshiHook = true;
          };
        };
      };

      unitTestFailures = lib.runTests unitTests;
    in
    {
      # 1. Pure Nix/NixOS behavioral unit tests.
      checks.config-unit-tests =
        pkgs.runCommandLocal "config-unit-tests"
          {
            FAILURES = builtins.toJSON unitTestFailures;
          }
          ''
            if [ "$FAILURES" != "[]" ]; then
              echo "Config unit test failures:" >&2
              echo "$FAILURES" >&2
              exit 1
            fi
            echo "All ${toString (builtins.length (builtins.attrNames unitTests))} config unit tests passed."
            touch $out
          '';

      # 2. Assert byte-level manifest parity between NixOS's embedded Hjem and
      # standalone `packages.hjem-relink-<host>` across every canonical host.
      checks.hjem-relink-parity =
        pkgs.runCommandLocal "hjem-relink-parity"
          {
            nativeBuildInputs = [
              pkgs.bash
              pkgs.bun
            ];
          }
          ''
            set -euo pipefail
            ${lib.concatMapStringsSep "\n" (
              name:
              let
                relinkPkg = config.packages."hjem-relink-${name}";
                osManifest = mkOsHjemManifest name;
              in
              ''
                bash -n "${relinkPkg}/bin/hjem-relink"
                bun run ${self}/tools/src/check-hjem-parity.ts "${name}" "${osManifest}" "${relinkPkg}/bin/hjem-relink"
              ''
            ) hjemHosts}
            touch $out
          '';

      # 3. Validate rendered Hjem config files (JSON/TOML syntax and zero
      # unrendered `@nixos:` / `@kroma:` markers) across every Hjem host.
      checks.rendered-configs =
        pkgs.runCommandLocal "rendered-configs"
          {
            nativeBuildInputs = [ pkgs.bun ];
          }
          ''
            set -euo pipefail
            ${lib.concatMapStringsSep "\n" (
              name:
              let
                osManifest = mkOsHjemManifest name;
              in
              ''
                bun run ${self}/tools/src/check-rendered-configs.ts "${name}" "${osManifest}"
              ''
            ) hjemHosts}
            touch $out
          '';

      # 4. Type-check and unit-test the TypeScript config & tooling (`config/` + `tools/`).
      checks.tools-typecheck =
        pkgs.runCommandLocal "tools-typecheck"
          {
            nativeBuildInputs = [ pkgs.typescript ];
          }
          ''
            tsc --noEmit -p ${self}/tsconfig.json
            touch $out
          '';

      checks.tools-test =
        pkgs.runCommandLocal "tools-test"
          {
            nativeBuildInputs = [ pkgs.bun ];
          }
          ''
            export HOME="$TMPDIR"
            bun test ${self}/tools/tests
            touch $out
          '';

      # 5. Assert `config/generated/*.json` is byte-for-byte in sync with `config/*.ts`.
      checks.config-sync =
        pkgs.runCommandLocal "config-sync"
          {
            nativeBuildInputs = [ pkgs.bun ];
          }
          ''
            bun run ${self}/tools/src/build-config.ts --check ${self}/config/generated
            touch $out
          '';
    };
}
