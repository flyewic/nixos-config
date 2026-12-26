{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.prismlauncher.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.prismlauncher ];
  };
}
