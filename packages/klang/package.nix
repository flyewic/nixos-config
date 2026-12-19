{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  alsa-lib,
  pipewire,
  lilv,
  serd,
  fontconfig,
  libxkbcommon,
  libGL,
  vulkan-loader,
  wayland,
  libxcb,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
}:
let
  pipewireLibs = [
    alsa-lib
    pipewire
    lilv
    serd
  ];

  guiLibs = [
    fontconfig
    libxkbcommon
    libGL
    vulkan-loader
    wayland
    libxcb
    libx11
    libxcursor
    libxi
    libxrandr
  ];
in
stdenv.mkDerivation rec {
  pname = "klang";
  version = "0.3.1";

  src = fetchurl {
    url = "https://github.com/flyewic/klang/releases/download/v${version}/klang-v${version}-x86_64-unknown-linux-gnu.tar.xz";
    sha256 = "09bc77e5e87f267b143e8b8b08d7d1be8516c29b3e7dd9f6cbf485e314f2727d";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = pipewireLibs ++ guiLibs ++ [ stdenv.cc.cc.lib ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/share"
    cp -r bin/* "$out/bin/"
    chmod +x "$out/bin/"*
    cp -r share/* "$out/share/"
    if [ -x "$out/bin/klang-gui" ]; then
      wrapProgram "$out/bin/klang-gui" \
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath guiLibs}"
    fi
    runHook postInstall
  '';

  meta = {
    description = "Daemon-first Linux PipeWire audio router, virtual device manager, and real-time DSP platform";
    homepage = "https://github.com/flyewic/klang";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "klang";
  };
}
