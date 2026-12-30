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
  options.configTests = lib.mkOption {
    type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.attrs);
    default = { };
    description = "Co-located pure Nix unit test suites evaluated in checks.config-unit-tests.";
  };

  config = {
    # type: perSystem :: PerSystemFn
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
          flakeConfig.flake.lib.mkHjemManifest {
            inherit pkgs hjemLib;
            name = "os-manifest-${name}.json";
            hjemUser = hostCfgs.${name}.hjem.users.${userName};
          };

        testLib = {
          forAll = items: pred: {
            expr = lib.filter (x: !(pred x)) items;
            expected = [ ];
          };
          throws = expr: {
            expr = !(builtins.tryEval (builtins.deepSeq expr true)).success;
            expected = true;
          };
          notThrows = expr: {
            expr = (builtins.tryEval (builtins.deepSeq expr true)).success;
            expected = true;
          };
        };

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
          testAllHostsUseDeterminateNix = testLib.forAll canonicalHosts (
            name:
            let
              cfg = hostCfgs.${name};
            in
            cfg.determinate.enable
            && !cfg.nix.channel.enable
            && cfg.nix.registry.nixpkgs.flake == inputs.nixpkgs
            && !(lib.elem "https://install.determinate.systems" (cfg.nix.settings.extra-substituters or [ ]))
          );

          # --- Hjem & theming invariants ---
          testAllHostsEnableHjemWithoutDuplicateAdwGtk3 = testLib.forAll hjemHosts (
            name:
            let
              cfg = hostCfgs.${name};
              hjemUser = cfg.hjem.users.${userName};
              pkgNames = map (p: p.pname or p.name or "") hjemUser.packages;
            in
            cfg.hjem.clobberByDefault && hjemUser.enable && !(lib.elem "adw-gtk3" pkgNames)
          );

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

        coLocatedTests = lib.concatMapAttrs (
          suiteName: suiteFn:
          lib.mapAttrs' (testName: testCase: lib.nameValuePair "test_${suiteName}_${testName}" testCase)
            (suiteFn {
              inherit
                canonicalHosts
                hostCfgs
                hjemHosts
                userName
                lib
                ;
              tests = testLib;
            })
        ) flakeConfig.configTests;

        allUnitTests = unitTests // coLocatedTests;
        unitTestFailures = lib.runTests allUnitTests;
        totalUnitTests = builtins.length (builtins.attrNames allUnitTests);
        formatFailure =
          f:
          "  - ${f.name}\n    expected: ${builtins.toJSON f.expected}\n    got:      ${builtins.toJSON f.result}";
        failureReport =
          if unitTestFailures == [ ] then
            ""
          else
            "FAIL (${toString (builtins.length unitTestFailures)} failed, ${
              toString (totalUnitTests - builtins.length unitTestFailures)
            } passed):\n${lib.concatMapStringsSep "\n" formatFailure unitTestFailures}";
      in
      {
        # 1. Pure Nix/NixOS behavioral unit tests.
        checks.config-unit-tests =
          pkgs.runCommandLocal "config-unit-tests"
            {
              FAILURE_REPORT = failureReport;
            }
            ''
              if [ -n "$FAILURE_REPORT" ]; then
                printf '%s\n' "$FAILURE_REPORT" >&2
                exit 1
              fi
              echo "All ${toString totalUnitTests} config unit tests passed."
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

        # 4. Type-check and unit-test the TypeScript repo tooling under `tools/`.
        checks.tools-typecheck =
          pkgs.runCommandLocal "tools-typecheck"
            {
              nativeBuildInputs = [ pkgs.typescript ];
            }
            ''
              tsc --noEmit -p ${self}/tools/tsconfig.json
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
      };
  };
}
