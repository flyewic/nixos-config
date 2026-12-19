{ ... }:
{
  den.aspects.btop.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.btop ];
  };
}
