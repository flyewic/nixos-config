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
