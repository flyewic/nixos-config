{ den, ... }:
{
  den.aspects.preset-graphical = {
    includes = with den.aspects; [
      pipewire
      noctalia
      theme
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
        fonts.packages = [ pkgs.nerd-fonts."jetbrains-mono" ];
      };
  };
}
