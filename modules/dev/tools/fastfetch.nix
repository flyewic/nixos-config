{ ... }:
{
  den.aspects.fastfetch.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.fastfetch ];
  };
}
