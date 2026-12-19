{ den, ... }:
{
  den.aspects.preset-workstation.includes = with den.aspects; [
    preset-common
    preset-dev
    preset-graphical
    preset-apps
    nvidia
    steam
    faugus
    lutris
    heroic
    protonplus
    goverlay
    mangohud
    prismlauncher
    printing
    bluetooth
    mullvad
    greetd
    hibernate
    easyeffects
  ];
}
