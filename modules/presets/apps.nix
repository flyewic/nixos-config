{ den, ... }:
{
  den.aspects.preset-apps.includes = with den.aspects; [
    flatpak
    bitwarden
    spotify
    goofcord
    signal
    zen
    ardia
    opencode-desktop
    telegram-desktop
    thunderbird
    kdeconnect
    haruna
    finsh
    qbittorrent
  ];
}
