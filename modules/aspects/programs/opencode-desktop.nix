{ ... }:
{
  den.aspects.opencode-desktop.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.opencode-desktop ];
  };
}
