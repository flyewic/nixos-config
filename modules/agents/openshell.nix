{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.openshell.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.openshell ];
    };
}
