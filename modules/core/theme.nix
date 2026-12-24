{ inputs, self, ... }:
{
  flake-file.inputs.kroma = {
    url = "github:flyewic/kroma";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.nix-splice.follows = "nix-splice";
  };

  den.aspects.theme = {
    nixos =
      { pkgs, ... }:
      {
        imports = [ inputs.kroma.nixosModules.default ];

        # Single source of truth for NixOS, Hjem, hjem-rum, Noctalia, GTK, Qt,
        # terminals, launcher, and nix-splice colors.
        kroma = {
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

        services.displayManager.noctalia-greeter.settings.appearance.hide_logo = true;
      };
  };
}
