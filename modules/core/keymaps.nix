{ inputs, ... }:
let
  chordConfig =
    { config, ... }:
    {
      chord = {
        enable = true;

        editor = {
          paragraphUp = "ctrl+up";
          paragraphDown = "ctrl+down";
          hover = "alt+a";
          toggleSidebar = "ctrl+shift+b";
        };

        terminal = {
          copy = "ctrl+shift+c";
          paste = "ctrl+shift+v";
          splitRight = [
            "alt+n"
            "ctrl+shift+o"
          ];
          splitDown = [
            "alt+shift+n"
            "ctrl+shift+e"
          ];
          paneClose = [
            "alt+x"
            "ctrl+shift+x"
          ];
          paneZoom = [
            "alt+z"
            "ctrl+shift+z"
          ];
          focusLeft = [
            "alt+h"
            "alt+left"
          ];
          focusDown = [
            "alt+j"
            "alt+down"
          ];
          focusUp = [
            "alt+k"
            "alt+up"
          ];
          focusRight = [
            "alt+l"
            "alt+right"
          ];
          tabNew = [
            "alt+t"
            "ctrl+shift+t"
          ];
          tabClose = [
            "alt+shift+x"
            "ctrl+shift+w"
          ];
          tabNext = [
            "ctrl+tab"
            "ctrl+pagedown"
            "alt+bracketright"
            "alt+shift+right"
          ];
          tabPrev = [
            "ctrl+shift+tab"
            "ctrl+pageup"
            "alt+bracketleft"
            "alt+shift+left"
          ];
          zoomIn = [
            "ctrl+equal"
            "ctrl+plus"
          ];
          zoomOut = "ctrl+minus";
          zoomReset = "ctrl+0";
        };

        wm = {
          overview = [
            "mod+d"
            "mod+tab"
          ];
          closeWindow = "mod+q";
          maximize = "mod+f";
          fullscreen = "mod+shift+f";
          toggleFloat = "mod+shift+t";
          quit = "mod+shift+e";
          focusLeft = [
            "mod+left"
            "mod+h"
          ];
          focusDown = [
            "mod+down"
            "mod+j"
          ];
          focusUp = [
            "mod+up"
            "mod+k"
          ];
          focusRight = [
            "mod+right"
          ];
          moveLeft = [
            "mod+shift+left"
            "mod+shift+h"
          ];
          moveDown = [
            "mod+shift+down"
            "mod+shift+j"
          ];
          moveUp = [
            "mod+shift+up"
            "mod+shift+k"
          ];
          moveRight = [
            "mod+shift+right"
            "mod+shift+l"
          ];

          exec = [
            {
              key = "mod+return";
              cmd = [ "foot" ];
              desc = "Open Terminal";
            }
            {
              key = "mod+e";
              cmd = [ "luciole" ];
              desc = "File Manager";
            }
            {
              key = "mod+b";
              cmd = [
                "flatpak"
                "run"
                "app.zen_browser.zen"
              ];
              desc = "Open Browser";
            }
            {
              key = "mod+space";
              cmd = [
                "noctalia"
                "msg"
                "panel-toggle"
                "launcher"
              ];
              desc = "Application Launcher";
            }
            {
              key = "mod+v";
              cmd = [
                "noctalia"
                "msg"
                "panel-toggle"
                "clipboard"
              ];
              desc = "Clipboard Manager";
            }
            {
              key = "mod+m";
              cmd = [
                "noctalia"
                "msg"
                "panel-toggle"
                "control-center"
              ];
              desc = "Control Center";
            }
            {
              key = "mod+x";
              cmd = [
                "noctalia"
                "msg"
                "panel-toggle"
                "session"
              ];
              desc = "Power Menu";
            }
            {
              key = "mod+comma";
              cmd = [
                "noctalia"
                "msg"
                "settings-toggle"
              ];
              desc = "Settings";
            }
            {
              key = "mod+n";
              cmd = [
                "noctalia"
                "msg"
                "panel-toggle"
                "notifications"
              ];
              desc = "Notification Center";
            }
            {
              key = if config.chord.modKey == "alt" then "ctrl+alt+l" else "mod+l";
              cmd = [
                "noctalia"
                "msg"
                "session"
                "lock"
              ];
              desc = "Lock Screen";
            }
            {
              key = "ctrl+alt+delete";
              cmd = [
                "noctalia"
                "msg"
                "panel-toggle"
                "control-center"
              ];
              desc = "Control Center";
            }
            {
              key = "audio_up";
              cmd = [
                "noctalia"
                "msg"
                "volume-up"
                "3"
              ];
              locked = true;
              repeat = true;
            }
            {
              key = "audio_down";
              cmd = [
                "noctalia"
                "msg"
                "volume-down"
                "3"
              ];
              locked = true;
              repeat = true;
            }
            {
              key = "audio_mute";
              cmd = [
                "noctalia"
                "msg"
                "volume-mute"
              ];
              locked = true;
            }
            {
              key = "mic_mute";
              cmd = [
                "noctalia"
                "msg"
                "mic-mute"
              ];
              locked = true;
            }
            {
              key = [
                "media_pause"
                "media_play"
              ];
              cmd = [
                "noctalia"
                "msg"
                "media"
                "toggle"
              ];
              locked = true;
            }
            {
              key = "media_prev";
              cmd = [
                "noctalia"
                "msg"
                "media"
                "previous"
              ];
              locked = true;
              repeat = true;
            }
            {
              key = "media_next";
              cmd = [
                "noctalia"
                "msg"
                "media"
                "next"
              ];
              locked = true;
              repeat = true;
            }
            {
              key = "brightness_up";
              cmd = [
                "noctalia"
                "msg"
                "brightness-up"
                "5"
              ];
              locked = true;
              repeat = true;
            }
            {
              key = "brightness_down";
              cmd = [
                "noctalia"
                "msg"
                "brightness-down"
                "5"
              ];
              locked = true;
              repeat = true;
            }
          ];
        };
      };
    };
in
{
  flake-file.inputs.chord = {
    url = "github:flyewic/chord";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.keymaps = {
    nixos = {
      imports = [
        inputs.chord.nixosModules.default
        chordConfig
      ];
      chord.hjemIntegration.enable = false;
    };

    hjem = {
      imports = [
        inputs.chord.hjemModules.default
        chordConfig
      ];
    };
  };
}
