{ den, self, ... }:
{
  den.aspects.preset-dev = {
    includes = with den.aspects; [
      fish
      zsh
      nushell
      git
      starship
      neovim
      zed
      zol
      opencode
      antigravity-cli
      agents
      devtools
      devenv
      malm
      sublime
      kate
      micro
      vim
      foot
      alacritty
      zellij
      herdr
    ];

    nixos =
      { pkgs, ... }:
      {
        # The login shell is our wrapped portable fish.
        users.defaultUserShell = self.packages.${pkgs.stdenv.hostPlatform.system}.fish;
      };
  };
}
