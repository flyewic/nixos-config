{
  lib,
  appimageTools,
  callPackage,
  sources ? callPackage ../_sources/generated.nix { },
}:
let
  inherit (sources.helium) pname version src;
  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm444 ${appimageContents}/helium.desktop \
      "$out/share/applications/helium.desktop"
    install -Dm444 ${appimageContents}/helium.png \
      "$out/share/icons/hicolor/256x256/apps/helium.png"
  '';

  meta = {
    description = "Private, fast, and honest web browser";
    homepage = "https://helium.computer/";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "helium";
  };
}
