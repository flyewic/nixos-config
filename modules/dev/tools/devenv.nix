{ ... }:
{
  den.aspects.devenv = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.devenv
          pkgs.cachix
        ];
        # Prebuilt devenv environments are substituted from its public cache.
        nix.settings = {
          extra-substituters = [ "https://devenv.cachix.org" ];
          extra-trusted-public-keys = [
            "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
          ];
        };
      };

    hjem = {
      rum.programs.direnv = {
        enable = true;
        integrations = {
          nix-direnv.enable = true;
          zsh.enable = true;
          nushell.enable = true;
        };
      };
    };
  };
}
