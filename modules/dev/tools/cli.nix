{ ... }:
{
  den.aspects.cli.nixos = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      ripgrep
      glow
      duf
      glances
      just
    ];
  };
}
