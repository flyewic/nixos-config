{ self, ... }:
{
  # Standalone portable Neovim wrapper (`nix run .#neovim` works anywhere).
  # Uses `wlib.modules.default` instead of `wlib.wrapperModules.neovim` to avoid
  # ~6s of unused plugin/provider module evaluation on every flake eval.
  # type: neovim :: WrapperModule
  flake.wrappers.neovim =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.modules.default ];
      package = pkgs.neovim-unwrapped;
    };

  den.aspects.neovim = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.neovim ];
      };
  };
}
