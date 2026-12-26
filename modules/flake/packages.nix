{ inputs, lib, ... }:
let
  packagesDir = ../../packages;
  entries =
    if builtins.pathExists packagesDir then
      lib.filterAttrs (
        name: type: type == "directory" && builtins.pathExists (packagesDir + "/${name}/package.nix")
      ) (builtins.readDir packagesDir)
    else
      { };

  callPackages =
    pkgs: lib.mapAttrs (name: _: pkgs.callPackage (packagesDir + "/${name}/package.nix") { }) entries;
in
{
  imports = [ inputs.wrappers.flakeModules.wrappers ];

  flake.overlays.default = final: _prev: callPackages final;

  # type: perSystem :: PerSystemFn
  perSystem =
    { pkgs, ... }:
    {
      packages = callPackages pkgs;
    };
}
