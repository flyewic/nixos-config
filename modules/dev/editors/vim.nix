{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.vim.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.vim ];
  };
}
