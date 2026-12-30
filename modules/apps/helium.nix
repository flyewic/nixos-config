{ self, ... }:
{
  # type: nixos :: NixosModule
  den.aspects.helium.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.helium
      ];
    };
}
