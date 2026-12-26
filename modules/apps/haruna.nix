{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.haruna.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.haruna ];
  };
}
