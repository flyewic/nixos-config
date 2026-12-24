{ self, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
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
