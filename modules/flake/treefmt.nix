{ inputs, ... }:
{
  imports = [ inputs.treefmt-nix.flakeModule ];
  # type: perSystem :: PerSystemFn
  perSystem =
    { ... }:
    {
      treefmt.programs = {
        nixfmt.enable = true;
        deadnix.enable = true;
      };
      treefmt.settings.global.excludes = [ "packages/_sources/*" ];
    };
}
