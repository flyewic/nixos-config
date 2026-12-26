{ den, self, ... }:
{
  # Headless CLI dev tooling (safe for builders and SSH-only hosts).
  den.aspects.preset-dev-cli = {
    includes = with den.aspects; [
      fish
      zsh
      nushell
      git
      worktrunk
      starship
      neovim
      claude-code
      omp
      openshell
      antigravity-cli
      agents
      devtools
      devenv
      podman
      malm
      micro
      zellij
    ];

    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        # The login shell is our wrapped portable fish.
        users.defaultUserShell = self.packages.${pkgs.stdenv.hostPlatform.system}.fish;
      };
  };
}
