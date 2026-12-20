{ den, ... }:
{
  den.aspects.preset-laptop = {
    includes = with den.aspects; [
      preset-common
      preset-dev
      preset-graphical
      preset-apps
      printing
      bluetooth
      mullvad
      greetd
      hibernate
      scx
    ];

    nixos = {
      services.power-profiles-daemon.enable = true;
    };
  };
}
