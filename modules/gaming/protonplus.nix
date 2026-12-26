{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.protonplus.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.protonplus ];
  };
}
