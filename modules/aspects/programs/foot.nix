{ ... }:
{
  den.aspects.foot = {
    nixos = {
      environment.sessionVariables.TERMINAL = "foot";
    };

    hjem = {
      rum.programs.foot = {
        enable = true;
        settings = {
          main = {
            font = "JetBrainsMono Nerd Font:size=13";
            pad = "8x8";
          };
          scrollback = {
            lines = 20000;
          };
          cursor = {
            style = "block";
            blink = "no";
          };
          mouse = {
            hide-when-typing = "yes";
          };
        };
      };
    };
  };
}
