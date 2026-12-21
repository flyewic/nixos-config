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
    };
}
