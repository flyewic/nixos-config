{ ... }:
{
  den.aspects.micro.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.micro ];
  };
}
