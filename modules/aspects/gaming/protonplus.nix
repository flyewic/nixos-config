{ ... }:
{
  den.aspects.protonplus.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.protonplus ];
  };
}
