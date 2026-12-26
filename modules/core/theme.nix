{
  inputs,
  lib,
  self,
  ...
}:
let
  mkKroma = pkgs: {
    enable = true;
    name = "dark-discord";
    polarity = "dark";
    scheme = inputs.kroma.lib.palettes.dark-discord;
    fonts = {
      monospace = {
        name = "JetBrainsMono Nerd Font";
        package = pkgs.nerd-fonts."jetbrains-mono";
      };
      sizes.terminal = 13;
    };
    cursor = {
      name = "Bibata-Modern-Classic";
      package = self.packages.${pkgs.stdenv.hostPlatform.system}.bibata-modern-classic;
      size = 24;
    };
  };
in
{
  flake-file.inputs.kroma = {
    url = "github:flyewic/kroma";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.nix-splice.follows = "nix-splice";
  };

  den.aspects.theme = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        imports = [ inputs.kroma.nixosModules.default ];

        # Single source of truth for NixOS, Hjem, hjem-rum, Noctalia, GTK, Qt,
        # terminals, launcher, and nix-splice colors. Hjem imports kroma
        # directly so standalone `hjem-relink` can evaluate without NixOS.
        kroma = mkKroma pkgs // {
          hjemIntegration.enable = false;
        };

        services.displayManager.noctalia-greeter.settings.appearance.hide_logo = true;
      };

    # type: hjem :: HjemModule
    hjem =
      { pkgs, ... }:
      {
        imports = [ inputs.kroma.hjemModules.default ];

        kroma = mkKroma pkgs // {
          installPackages = lib.mkDefault false;
          targets.gtk.themePackage = lib.mkDefault null;
        };
      };
  };
}
