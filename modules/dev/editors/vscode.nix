{ ... }:
{
  den.aspects.vscode = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        nixpkgs.config.allowUnfree = true;
        environment.systemPackages = [ pkgs.vscode ];
      };

    # type: hjem :: HjemModule
    hjem = {
      chord.targets.vscode.enable = true;
    };
  };
}
