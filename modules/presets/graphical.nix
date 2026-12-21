{ den, ... }:
{
  den.aspects.preset-graphical = {
    includes = with den.aspects; [
      pipewire
      noctalia
      theme
      keymaps
      fuzzel
      luciole
      klang
      udev
    ];

    nixos =
      { pkgs, ... }:
      {
        services.xserver.enable = false;
        xdg.portal.enable = true;
        environment.systemPackages = [ pkgs.wl-clipboard ];
      };
  };
}
