{ config, ... }:
let
  user = config.identity.username;
in
{
  den.aspects.podman.nixos =
    { pkgs, ... }:
    {
      virtualisation.podman = {
        enable = true;
        dockerCompat = true;
        defaultNetwork.settings.dns_enabled = true;
      };

      users.users.${user}.extraGroups = [ "podman" ];

      environment.systemPackages = [ pkgs.podman-compose ];
    };
}
