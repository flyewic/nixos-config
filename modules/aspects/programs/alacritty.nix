{ ... }:
{
  den.aspects.alacritty.hjem = {
    rum.programs.alacritty = {
      enable = true;
      settings = {
        general.live_config_reload = true;

        env = {
          TERM = "xterm-256color";
          WINIT_X11_SCALE_FACTOR = "1.0";
        };

        window = {
          dimensions = {
            columns = 100;
            lines = 30;
          };
          padding = {
            x = 8;
            y = 8;
          };
          dynamic_padding = true;
          decorations = "None";
          opacity = 0.8;
          blur = true;
          class = {
            instance = "Alacritty";
            general = "Alacritty";
          };
        };

        scrolling = {
          history = 20000;
          multiplier = 3;
        };

        font = {
          normal = {
            family = "JetBrainsMono Nerd Font";
            style = "Regular";
          };
          bold = {
            family = "JetBrainsMono Nerd Font";
            style = "Bold";
          };
          italic = {
            family = "JetBrainsMono Nerd Font";
            style = "Italic";
          };
          bold_italic = {
            family = "JetBrainsMono Nerd Font";
            style = "Bold Italic";
          };
          size = 13.0;
        };

        colors = {
          draw_bold_text_with_bright_colors = true;
        };

        selection = {
          semantic_escape_chars = ",│`|:\"' ()[]{}<>\t";
          save_to_clipboard = true;
        };

        cursor = {
          style = {
            shape = "Block";
            blinking = "Off";
          };
          unfocused_hollow = true;
        };

        mouse = {
          hide_when_typing = true;
          bindings = [
            {
              mouse = "Middle";
              mods = "None";
              action = "PasteSelection";
            }
          ];
        };
      };
    };
  };
}
