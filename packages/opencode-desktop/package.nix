{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  dpkg,
  makeWrapper,
  alsa-lib,
  at-spi2-atk,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  glib,
  libGL,
  libdrm,
  libgbm,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxkbcommon,
  libxrandr,
  libxrender,
  nspr,
  nss,
  pango,
  vulkan-loader,
  wayland,
  zlib,
}:
let
  runtimeLibs = [
    alsa-lib
    at-spi2-atk
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    glib
    libGL
    libdrm
    libgbm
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
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    vulkan-loader
    wayland
    zlib
  ];
in
stdenv.mkDerivation rec {
  pname = "opencode-desktop";
  version = "2.6.5";

  src = fetchurl {
    url = "https://github.com/anomalyco/opencode/releases/download/v${version}/opencode-desktop-linux-amd64.deb";
    sha256 = "560b1c5be8e11e9564a8a824bd5def0e96f0cec218bbd4b1e8203055ade458a0";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeWrapper
  ];

  buildInputs = runtimeLibs;

  dontConfigure = true;
  dontBuild = true;
  # Preserve appended payload in the bundled opencode-cli binary.
  dontStrip = true;

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/share"
    install -m755 usr/bin/opencode "$out/bin/opencode-desktop"
    cp -r usr/share/applications usr/share/icons usr/share/opencode "$out/share/"
    chmod +x "$out/share/opencode/opencode-cli"

    substituteInPlace \
      "$out/share/applications/ai.opencode.desktop.desktop" \
      "$out/share/applications/opencode-desktop.desktop" \
      --replace-fail "Exec=/usr/bin/opencode" "Exec=opencode-desktop"

    wrapProgram "$out/bin/opencode-desktop" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}" \
      --set-default OPENCODE_DISABLE_AUTOUPDATE 1
    runHook postInstall
  '';

  meta = {
    description = "OpenCode native desktop client (Rune)";
    homepage = "https://opencode.ai";
    changelog = "https://github.com/anomalyco/opencode/releases/tag/v${version}";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "opencode-desktop";
  };
}
