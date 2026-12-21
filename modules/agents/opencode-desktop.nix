{ self, ... }:
{
  den.aspects.opencode-desktop.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.opencode-desktop
      ];
    };
}
