{ ... }:
{
  den.aspects.zed.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs."zed-editor" ];
  };
}
