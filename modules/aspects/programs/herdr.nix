{ self, ... }:
{
  den.aspects.herdr.nixos =
    { pkgs, ... }:
    let
      custom = self.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      environment.systemPackages = [
        custom.herdr-core
        custom.herdr-app
      ];
    };
}
