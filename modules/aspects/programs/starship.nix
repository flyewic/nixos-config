{ inputs, lib, ... }:
let
  fallbackPalette = inputs.kroma.lib.targets.mkStarshipPalette (
    inputs.kroma.lib.mkPalette {
      scheme = inputs.kroma.lib.palettes.dark-discord;
      name = "dark-discord";
    }
  );
in
{
  den.aspects.starship.hjem = {
    rum.programs.starship = {
      enable = true;
      integrations = {
        nushell.enable = true;
        zsh.enable = true;
      };
      settings = {
        add_newline = true;
        # Fallback for hosts without `theme` (e.g. preset-builder); overridden by kroma's mkDefault.
        palette = lib.mkOptionDefault "dark-discord";
        palettes."dark-discord" = lib.mapAttrs (_: lib.mkOptionDefault) fallbackPalette;

        format = "$username$hostname$directory$git_branch$git_state$git_status$line_break$character";
        right_format = "$jobs$nix_shell$python$cmd_duration";

        username = {
          show_always = false;
          format = "[$user]($style)";
          style_user = "muted";
          style_root = "red";
        };

        hostname = {
          ssh_only = true;
          ssh_symbol = "󰣀 ";
          format = "[@$hostname ]($style)";
          style = "muted";
        };

        directory = {
          style = "bold blue";
          truncation_length = 3;
          truncate_to_repo = true;
          read_only = " 󰌾";
          read_only_style = "red";
        };

        git_branch = {
          symbol = "󰘬 ";
          format = "[$symbol$branch]($style)";
          style = "muted";
        };

        git_status = {
          format = "[[(*$conflicted$untracked$modified$staged$renamed$deleted)](rose) ($ahead_behind$stashed)]($style)";
          style = "cyan";
          conflicted = "​";
          untracked = "​";
          modified = "​";
          staged = "​";
          renamed = "​";
          deleted = "​";
          stashed = "≡";
          ahead = "⇡\${count}";
          behind = "⇣\${count}";
          diverged = "⇕⇡\${ahead_count}⇣\${behind_count}";
        };

        git_state = {
          format = ''\([$state( $progress_current/$progress_total)]($style)\)'';
          style = "orange";
        };

        nix_shell = {
          symbol = "󱄅 ";
          format = "[$symbol$state]($style) ";
          impure_msg = "nix";
          pure_msg = "nix*";
          style = "cyan";
        };

        cmd_duration = {
          min_time = 2000;
          format = "[󰔟 $duration]($style)";
          style = "yellow";
        };

        jobs = {
          symbol = "✦";
          format = "[$symbol$number]($style) ";
          style = "purple";
        };

        python = {
          format = "[$virtualenv]($style) ";
          style = "muted";
          detect_extensions = [ ];
          detect_files = [ ];
        };

        character = {
          success_symbol = "[❯](purple)";
          error_symbol = "[❯](red)";
          vimcmd_symbol = "[❮](green)";
        };
      };
    };
  };
}
