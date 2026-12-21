{ inputs, ... }:
{
  imports = [ inputs.treefmt-nix.flakeModule ];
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
