{ ... }:
{
  # type: nixos :: NixosModule
  den.aspects.sublime.nixos = { pkgs, ... }: {
    nixpkgs.config.allowUnfree = true;
    environment.systemPackages = [
      pkgs.sublime4
      pkgs.sublime-merge
    ];
  };
}
