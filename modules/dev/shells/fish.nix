{ inputs, self, ... }:
let
  functionDir = ./fish/functions;
  palette = inputs.kroma.lib.mkPalette {
    scheme = inputs.kroma.lib.palettes.dark-discord;
    name = "dark-discord";
  };
  fishColors = inputs.kroma.lib.targets.mkFishColors palette;
  fzfOpts = inputs.kroma.lib.targets.mkFzfOpts palette;
in
{
  # Standalone portable Fish wrapper (`nix run .#fish` works anywhere with
  # custom functions, zoxide, fzf, bat, delta, and worktrunk baked in).
  # type: fish :: WrapperModule
  flake.wrappers.fish =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.wrapperModules.fish ];

      # Let Fish load its built-in syntax/autosuggestion theme, NixOS completions,
      # and user fish_variables while still sourcing our wrapped config via --init-command.
      flags."--no-config" = false;

      runtimePkgs = with pkgs; [
        bat
        delta
        erdtree
        fzf
        nix-your-shell
        pkgs."flow-control"
        starship
        worktrunk
        zoxide
      ];

      configFile.content = ''
        if not set -q SSH_AUTH_SOCK; and test -S "$HOME/.bitwarden-ssh-agent.sock"
          set -gx SSH_AUTH_SOCK "$HOME/.bitwarden-ssh-agent.sock"
        end
        set -p fish_function_path ${functionDir}
        if status is-interactive
          set fish_greeting
          ${fishColors}
          set -gx FZF_DEFAULT_OPTS "${fzfOpts}"
          zoxide init fish | source
          starship init fish | source
          nix-your-shell fish | source
          if command -q direnv
            direnv hook fish | source
          end
          if command -q malm
            malm activate fish | source
          end
          if command -q wt
            complete --keep-order --exclusive --command wt --arguments '(test -n "$WORKTRUNK_BIN"; or set -l WORKTRUNK_BIN (type -P wt 2>/dev/null); and COMPLETE=fish $WORKTRUNK_BIN -- (commandline --current-process --tokenize --cut-at-cursor) (commandline --current-token))'
          end
        end
      '';
    };

  den.aspects.fish = {
    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      let
        wrappedFish = self.packages.${pkgs.stdenv.hostPlatform.system}.fish;
      in
      {
        programs.fish = {
          enable = true;
          package = wrappedFish;
        };
      };
  };
}
