{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  alsa-lib,
  fontconfig,
  freetype,
  libGL,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  libxcb,
  openssl,
  vulkan-loader,
  wayland,
  zlib,
}:
let
  runtimeLibs = [
    alsa-lib
    fontconfig
    freetype
    libGL
    libxkbcommon
    libx11
    libxcursor
    libxi
    libxrandr
    libxcb
    openssl
    vulkan-loader
    wayland
    zlib
  ];
in
stdenv.mkDerivation rec {
  pname = "herdr-app";
  version = "0.1.21";

  src = fetchurl {
    url = "https://releases.herdr.dev/app/${version}/herdr-app-linux-x86_64.tar.gz";
    sha256 = "bcd5055b2309268cdd9e7fa4b6ddfa3e3abc5c6ffb133dcbe61cea44a4a51d35";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    copyDesktopItems
  ];

  buildInputs = runtimeLibs ++ [ stdenv.cc.cc.lib ];

  dontConfigure = true;
  dontBuild = true;

  desktopItems = [
    (makeDesktopItem {
      name = "herdr-app";
      desktopName = "Herdr";
      comment = "Terminals and coding agents that keep running";
      exec = "herdr-app";
      icon = "herdr-app";
      categories = [ "Development" ];
      startupWMClass = "herdr-app";
    })
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/herdr-app" "$out/bin" "$out/share/icons/hicolor/scalable/apps"
    cp -r ./* "$out/lib/herdr-app/"
    chmod +x "$out/lib/herdr-app/herdr-app"
    if [ -f "$out/lib/herdr-app/herdr-app.svg" ]; then
      cp "$out/lib/herdr-app/herdr-app.svg" "$out/share/icons/hicolor/scalable/apps/herdr-app.svg"
    fi
    makeWrapper "$out/lib/herdr-app/herdr-app" "$out/bin/herdr-app" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"
    runHook postInstall
  '';

  meta = {
    description = "Desktop app for terminals and coding agents powered by herdr-core";
    homepage = "https://github.com/herdrdev/herdr-app";
    platforms = [ "x86_64-linux" ];
    mainProgram = "herdr-app";
  };
}
