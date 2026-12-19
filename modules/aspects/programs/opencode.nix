{ ... }:
{
  den.aspects.opencode.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.opencode ];
  };
}
