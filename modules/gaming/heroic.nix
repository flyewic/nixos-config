{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.heroic.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.heroic ];
  };
}
