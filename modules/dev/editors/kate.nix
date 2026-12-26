{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.kate.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.kdePackages.kate ];
  };
}
