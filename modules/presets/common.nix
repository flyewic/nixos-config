{ den, ... }:
{
  den.aspects.preset-common.includes = with den.aspects; [
    nix
    nix-ld
    kernel
    zram
    users
    locale
    keyboard
    network
    openssh
    nh
    fastfetch
    btop
    cli
    yazi
    oo7
  ];
}
