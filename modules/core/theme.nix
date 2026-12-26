{
  inputs,
  lib,
  self,
  ...
}:
let
  themeCfg = (import ../../config/generated/core.nix).theme;
  # type: mkKroma :: Pkgs -> { ... }
  mkKroma = pkgs: {
    enable = true;
    inherit (themeCfg) name polarity;
    scheme = inputs.kroma.lib.palettes.${themeCfg.name};
    fonts = {
      monospace = {
        inherit (themeCfg.fonts.monospace) name;
        package = pkgs.nerd-fonts."jetbrains-mono";
      };
      sizes = {
        inherit (themeCfg.fonts.sizes) terminal;
      };
    };
    cursor = {
      inherit (themeCfg.cursor) name size;
      package = self.packages.${pkgs.stdenv.hostPlatform.system}.bibata-modern-classic;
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

        services.displayManager.noctalia-greeter.settings.appearance.hide_logo = themeCfg.greeter.hideLogo;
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
