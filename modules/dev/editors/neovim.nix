{ self, ... }:
{
  # Standalone portable Neovim wrapper (`nix run .#neovim` works anywhere).
  flake.wrappers.neovim =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.wrapperModules.neovim ];
      package = pkgs.neovim-unwrapped;
    };

  den.aspects.neovim = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.neovim ];
      };
  };
}
