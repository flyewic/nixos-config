{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.thunderbird.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.thunderbird ];
  };
}
