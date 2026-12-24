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
      power
      scx
    ];
  };
}
