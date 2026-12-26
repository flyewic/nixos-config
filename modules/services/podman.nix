{ config, ... }:
let
  user = config.identity.username;
in
{
  # type: nixos :: NixosModule
  den.aspects.podman.nixos =
    { pkgs, ... }:
    {
      virtualisation.podman = {
        enable = true;
        dockerCompat = true;
        defaultNetwork.settings.dns_enabled = true;
      };

      users.users.${user}.extraGroups = [ "podman" ];

      # `podman compose` uses the rootless user podman.socket with Go Compose v2
      # (standalone CLI, no Docker daemon).
      environment.systemPackages = [ pkgs.docker-compose ];
    };
}
