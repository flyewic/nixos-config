{ ... }:
{
  den.aspects.antigravity-cli.nixos =
    { pkgs, ... }:
    {
      nixpkgs.config.allowUnfree = true;
      environment.systemPackages = [ pkgs.antigravity-cli ];
    };
}
