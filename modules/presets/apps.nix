{ den, ... }:
{
  den.aspects.preset-apps.includes = with den.aspects; [
    flatpak
    bitwarden
    spotify
    goofcord
    signal
    zen
    opencode-desktop
    telegram-desktop
    thunderbird
    kdeconnect
    haruna
    qbittorrent
  ];
}
