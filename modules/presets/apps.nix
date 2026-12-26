{ den, ... }:
{
  den.aspects.preset-apps.includes = with den.aspects; [
    flatpak
    bitwarden
    spotify
    goofcord
    signal
    zen
    telegram-desktop
    thunderbird
    kdeconnect
    haruna
    finsh
    qbittorrent
  ];
}
