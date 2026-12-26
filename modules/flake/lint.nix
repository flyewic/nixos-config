{
  inputs,
  lib,
  self,
  ...
}:
let
  tixBaseVersion =
    (fromTOML (builtins.readFile "${inputs.tix}/Cargo.toml")).workspace.package.version;
  tixVersion = "${tixBaseVersion}+${inputs.tix.shortRev or "dirty"}";
in
{
  flake-file.inputs = {
    forge.url = "github:0xtlt/forge";
    tix = {
      url = "github:JRMurr/tix";
      flake = false;
    };
  };

  # type: perSystem :: PerSystemFn
  perSystem =
    {
      config,
      inputs',
      pkgs,
      ...
    }:
    let
      rawTixConfig = fromTOML (builtins.readFile "${self}/tix.toml");
      hjemCiFallback = pkgs.writeText "hjem-ci-fallback.tix" ''
        type HjemConfig = {
          user: string,
          directory: path | string,
          clobberFiles: bool,
          enable: bool,
          packages: [Derivation],
          files: { _: any },
          xdg: {
            config: { files: { _: any }, directory: path | string, ... },
            data: { files: { _: any }, directory: path | string, ... },
            cache: { files: { _: any }, directory: path | string, ... },
            state: { files: { _: any }, directory: path | string, ... },
            ...
          },
          rum: { ... },
          agents: { ... },
          programs: { ... },
          splice: {
            vars: { ... },
            renderFile: path -> string,
            ...
          },
          kroma: { ... },
          chord: { ... },
          hjemRelink: {
            hooks: { _: { patterns: [string], command: string, ... } },
            ...
          },
          ...
        };
      '';
      ciTixConfig =
        let
          withoutGenerate =
            if rawTixConfig ? stubs then
              let
                stubsRest = removeAttrs rawTixConfig.stubs [ "generate" ];
              in
              removeAttrs rawTixConfig [ "stubs" ] // lib.optionalAttrs (stubsRest != { }) { stubs = stubsRest; }
            else
              rawTixConfig;
          withCiContexts =
            if withoutGenerate ? context then
              withoutGenerate
              // {
                context = builtins.mapAttrs (
                  _: ctx:
                  if ctx ? stubs then
                    ctx
                    // {
                      stubs = map (s: if s == "@hjem" then "./hjem-ci-fallback.tix" else s) ctx.stubs;
                    }
                  else
                    ctx
                ) withoutGenerate.context;
              }
            else
              withoutGenerate;
        in
        (pkgs.formats.toml { }).generate "tix.ci.toml" withCiContexts;
    in
    {
      # Build `tix` with `0xtlt/forge` (zero-LLVM Rust backend) to cut source
      # rebuilds from ~6m19s down to ~1m46s on `flake.lock` updates.
      packages.tix = pkgs.stdenv.mkDerivation {
        pname = "tix";
        version = tixVersion;
        src = inputs.tix;

        TIX_VERSION = tixVersion;

        cargoDeps = pkgs.rustPlatform.importCargoLock {
          lockFile = "${inputs.tix}/Cargo.lock";
        };

        nativeBuildInputs = [
          pkgs.rustPlatform.cargoSetupHook
          inputs'.forge.packages.default
          pkgs.gnumake
        ];

        buildPhase = ''
          runHook preBuild
          unset JEMALLOC_OVERRIDE
          export HOME="$TMPDIR"
          export FORGE_HOME="$TMPDIR/.forge"
          forge build --release --offline --locked --bin tix
          runHook postBuild
        '';

        installPhase = ''
          runHook preInstall
          install -Dm755 target/release/tix "$out/bin/tix"
          install -Dm644 stubs/lib.tix "$out/share/tix/lib.tix"
          install -Dm644 nix/generate-stubs-runtime.nix "$out/share/tix/generate-stubs-runtime.nix"
          install -Dm644 tools/extract-options.nix "$out/share/tix/extract-options.nix"
          runHook postInstall
        '';

        meta = {
          description = "Static type checker and LSP for Nix";
          homepage = "https://github.com/JRMurr/tix";
          mainProgram = "tix";
        };
      };

      checks.nixf-diagnose =
        pkgs.runCommandLocal "nixf-diagnose"
          {
            nativeBuildInputs = [
              pkgs.findutils
              pkgs.nixf-diagnose
            ];
          }
          ''
            find ${self}/modules ${self}/packages \
              -path '${self}/packages/_sources' -prune -o \
              -name '*.nix' -type f -print0 \
              | xargs -0 nixf-diagnose
            touch $out
          '';

      checks.tix =
        pkgs.runCommandLocal "tix-check"
          {
            nativeBuildInputs = [ config.packages.tix ];
          }
          ''
            mkdir work
            ln -s ${self}/flake.nix work/flake.nix
            ln -s ${self}/modules work/modules
            ln -s ${self}/packages work/packages
            ln -s ${self}/stubs work/stubs
            ln -s ${hjemCiFallback} work/hjem-ci-fallback.tix
            ln -s ${ciTixConfig} work/tix.ci.toml
            tix check --config work/tix.ci.toml
            touch $out
          '';

      checks.noctalia-plugins =
        pkgs.runCommandLocal "noctalia-plugins"
          {
            nativeBuildInputs = [
              pkgs.findutils
              pkgs.noctalia
            ];
          }
          ''
            export HOME="$TMPDIR"
            plugins=()
            while IFS= read -r -d "" manifest; do
              plugins+=("$(dirname "$manifest")")
            done < <(find ${self}/modules -name 'plugin.toml' -type f -print0)

            if [ "''${#plugins[@]}" -gt 0 ]; then
              noctalia plugins lint "''${plugins[@]}"
            fi
            touch $out
          '';
    };
}
