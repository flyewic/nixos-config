{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.devtools.nixos = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      go
      rustup
      bun
      cmake
      gh
      gopls
      jdt-language-server
    ];
  };
}
