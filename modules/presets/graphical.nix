{ den, ... }:
{
  den.aspects.preset-graphical = {
    includes = with den.aspects; [
      pipewire
      noctalia
      screen-recorder
      kanshi
      theme
      keymaps
      fuzzel
      luciole
      klang
      udev
    ];

    # type: nixos :: NixosModule
    nixos =
      { pkgs, ... }:
      {
        services.xserver.enable = false;
        xdg.portal.enable = true;
        environment.systemPackages = [ pkgs.wl-clipboard ];

        # Desktop/GUI libraries for unpatched Electron, wgpu, and AppImage binaries.
        # Keep mesa out of NIX_LD_LIBRARY_PATH so libGL/vulkan-loader dispatch via
        # /run/opengl-driver/lib on both Mesa and NVIDIA hosts.
        programs.nix-ld.libraries = with pkgs; [
          alsa-lib
          at-spi2-core
          cairo
          cups
          dbus
          fontconfig
          freetype
          gdk-pixbuf
          gtk3
          libGL
          libdrm
          libgbm
          libpulseaudio
          libx11
          libxcb
          libxcomposite
          libxcursor
          libxdamage
          libxext
          libxfixes
          libxi
          libxkbcommon
          libxrandr
          libxrender
          libxscrnsaver
          libxtst
          nspr
          nss
          pango
          vulkan-loader
          wayland
        ];
      };
  };
}
