{ inputs, ... }:
let
  # Single source of truth for system and user app colors.
  # Palette matches github:zangetsu02/dark-discord-theme and klang-dark.
  c = {
    base00 = "1a1a1e"; # background
    base01 = "121214"; # surface / sidebar
    base02 = "242428"; # muted / selection surface
    base03 = "777777"; # comments / bright black
    base04 = "84848c"; # muted foreground
    base05 = "c8c7c7"; # default foreground
    base06 = "dbd7ca"; # light foreground
    base07 = "ffffff"; # brightest foreground
    base08 = "cb7676"; # red / danger
    base09 = "d4976c"; # orange
    base0A = "e6cc77"; # yellow / warning
    base0B = "4d9375"; # green / success
    base0C = "5eaab5"; # cyan
    base0D = "5197ed"; # blue / accent
    base0E = "b08ed8"; # purple / violet
    base0F = "d9739f"; # rose / magenta
  };

  # Verified against Noctalia v5.8.0 `src/theme/fixed_palette_json.cpp`:
  # `parsePaletteFile` requires `dark.terminal` (and `light.terminal`) to be present.
  noctaliaTerminal = {
    normal = {
      black = "#${c.base01}";
      red = "#${c.base08}";
      green = "#${c.base0B}";
      yellow = "#${c.base0A}";
      blue = "#${c.base0D}";
      magenta = "#${c.base0F}";
      cyan = "#${c.base0C}";
      white = "#${c.base06}";
    };
    bright = {
      black = "#${c.base03}";
      red = "#${c.base08}";
      green = "#${c.base0B}";
      yellow = "#${c.base0A}";
      blue = "#${c.base0D}";
      magenta = "#${c.base0E}";
      cyan = "#${c.base0C}";
      white = "#${c.base07}";
    };
    foreground = "#${c.base05}";
    background = "#${c.base00}";
    cursor = "#${c.base05}";
    cursor_text = "#${c.base00}";
    selection_fg = "#${c.base06}";
    selection_bg = "#${c.base02}";
  };

  noctaliaPalette = {
    primary = "#${c.base0D}";
    on_primary = "#${c.base01}";
    secondary = "#${c.base0C}";
    on_secondary = "#${c.base01}";
    tertiary = "#${c.base0E}";
    on_tertiary = "#${c.base01}";
    error = "#${c.base08}";
    on_error = "#${c.base01}";
    surface = "#${c.base00}";
    on_surface = "#${c.base05}";
    surface_variant = "#${c.base01}";
    surface_container = "#${c.base01}";
    on_surface_variant = "#${c.base04}";
    outline = "#323238";
    outline_variant = "#${c.base02}";
    shadow = "#000000";
    hover = "#${c.base02}";
    on_hover = "#${c.base06}";
  };

  noctaliaPaletteFile = {
    version = 2;
    base = "Dark Discord";
    dark = noctaliaPalette // {
      terminal = noctaliaTerminal;
    };
    light = noctaliaPalette // {
      terminal = noctaliaTerminal;
    };
  };
in
{
  flake-file.inputs.stylix = {
    url = "github:nix-community/stylix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.theme = {
    nixos =
      { pkgs, ... }:
      {
        imports = [ inputs.stylix.nixosModules.stylix ];

        # NixOS-level Stylix targets: GTK, Qt, fontconfig, console, fish, etc.
        stylix = {
          enable = true;
          enableReleaseChecks = false;
          polarity = "dark";
          base16Scheme = c // {
            scheme = "Dark Discord";
            author = "zangetsu02 / klang-dark";
          };
          fonts = {
            monospace = {
              name = "JetBrainsMono Nerd Font";
              package = pkgs.nerd-fonts."jetbrains-mono";
            };
            sizes.terminal = 13;
          };
        };

        # Match Noctalia Greeter to the same Dark Discord palette.
        services.displayManager.noctalia-greeter.settings.appearance = {
          scheme = "Synced";
          theme_mode = "dark";
          hide_logo = true;
          font_family = "JetBrainsMono Nerd Font";
          palette = noctaliaPalette;
        };
      };

    # Hjem-level targets (since Stylix has no hjem module yet): keep Noctalia,
    # terminals, and launcher in lockstep with the exact same Dark Discord palette.
    hjem =
      { pkgs, ... }:
      let
        toml = pkgs.formats.toml { };
        json = pkgs.formats.json { };
      in
      {
        xdg.config.files = {
          "noctalia/config.toml".source = toml.generate "noctalia-config.toml" {
            shell.setup_wizard_enabled = false;
            wallpaper = {
              enabled = true;
              fill_mode = "crop";
              fill_color = "#${c.base00}";
              directory = "~/Pictures/Wallpapers";
            };
            theme = {
              mode = "dark";
              shell_mode = "follow";
              source = "custom";
              custom_palette = "dark-discord";
              templates = {
                enable_builtin_templates = false;
                enable_community_templates = false;
              };
            };
          };

          "noctalia/palettes/dark-discord.json" = {
            type = "copy";
            source = json.generate "dark-discord.json" noctaliaPaletteFile;
          };
        };

        xdg.data.files."noctalia/palettes/dark-discord.json" = {
          type = "copy";
          source = json.generate "dark-discord.json" noctaliaPaletteFile;
        };

        rum.programs.foot.settings.colors-dark = {
          background = c.base00;
          foreground = c.base05;
          cursor = "${c.base00} ${c.base05}";
          selection-foreground = c.base06;
          selection-background = c.base02;
          regular0 = c.base01;
          regular1 = c.base08;
          regular2 = c.base0B;
          regular3 = c.base0A;
          regular4 = c.base0D;
          regular5 = c.base0F;
          regular6 = c.base0C;
          regular7 = c.base06;
          bright0 = c.base03;
          bright1 = c.base08;
          bright2 = c.base0B;
          bright3 = c.base0A;
          bright4 = c.base0D;
          bright5 = c.base0E;
          bright6 = c.base0C;
          bright7 = c.base07;
        };

        rum.programs.kitty.settings = {
          background = "#${c.base00}";
          foreground = "#${c.base05}";
          cursor = "#${c.base05}";
          cursor_text_color = "#${c.base00}";
          selection_background = "#${c.base02}";
          selection_foreground = "#${c.base06}";
          active_tab_background = "#${c.base0D}";
          active_tab_foreground = "#${c.base01}";
          inactive_tab_background = "#${c.base01}";
          inactive_tab_foreground = "#${c.base04}";
          tab_bar_background = "#${c.base01}";
          color0 = "#${c.base01}";
          color1 = "#${c.base08}";
          color2 = "#${c.base0B}";
          color3 = "#${c.base0A}";
          color4 = "#${c.base0D}";
          color5 = "#${c.base0F}";
          color6 = "#${c.base0C}";
          color7 = "#${c.base06}";
          color8 = "#${c.base03}";
          color9 = "#${c.base08}";
          color10 = "#${c.base0B}";
          color11 = "#${c.base0A}";
          color12 = "#${c.base0D}";
          color13 = "#${c.base0E}";
          color14 = "#${c.base0C}";
          color15 = "#${c.base07}";
        };

        rum.programs.ghostty.settings = {
          background = "#${c.base00}";
          foreground = "#${c.base05}";
          cursor-color = "#${c.base05}";
          cursor-text = "#${c.base00}";
          selection-background = "#${c.base02}";
          selection-foreground = "#${c.base06}";
          palette = [
            "0=#${c.base01}"
            "1=#${c.base08}"
            "2=#${c.base0B}"
            "3=#${c.base0A}"
            "4=#${c.base0D}"
            "5=#${c.base0F}"
            "6=#${c.base0C}"
            "7=#${c.base06}"
            "8=#${c.base03}"
            "9=#${c.base08}"
            "10=#${c.base0B}"
            "11=#${c.base0A}"
            "12=#${c.base0D}"
            "13=#${c.base0E}"
            "14=#${c.base0C}"
            "15=#${c.base07}"
          ];
        };

        rum.programs.alacritty.settings.colors = {
          primary = {
            background = "#${c.base00}";
            foreground = "#${c.base05}";
          };
          cursor = {
            text = "#${c.base00}";
            cursor = "#${c.base05}";
          };
          selection = {
            text = "#${c.base06}";
            background = "#${c.base02}";
          };
          normal = {
            black = "#${c.base01}";
            red = "#${c.base08}";
            green = "#${c.base0B}";
            yellow = "#${c.base0A}";
            blue = "#${c.base0D}";
            magenta = "#${c.base0F}";
            cyan = "#${c.base0C}";
            white = "#${c.base06}";
          };
          bright = {
            black = "#${c.base03}";
            red = "#${c.base08}";
            green = "#${c.base0B}";
            yellow = "#${c.base0A}";
            blue = "#${c.base0D}";
            magenta = "#${c.base0E}";
            cyan = "#${c.base0C}";
            white = "#${c.base07}";
          };
        };

        rum.programs.fuzzel.settings.colors = {
          background = "${c.base00}ff";
          text = "${c.base05}ff";
          prompt = "${c.base04}ff";
          placeholder = "${c.base03}ff";
          input = "${c.base06}ff";
          match = "${c.base0D}ff";
          selection = "${c.base02}ff";
          selection-text = "${c.base07}ff";
          selection-match = "${c.base0D}ff";
          counter = "${c.base04}ff";
          border = "${c.base0D}ff";
        };
      };
  };
}
