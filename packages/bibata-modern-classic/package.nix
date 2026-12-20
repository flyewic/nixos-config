{
  lib,
  stdenvNoCC,
  fetchurl,
  python3,
  sizes ? [
    24
    32
    40
    48
  ],
}:
let
  sizesCsv = lib.concatMapStringsSep "," toString sizes;
in
stdenvNoCC.mkDerivation rec {
  pname = "bibata-modern-classic";
  version = "2.0.7";

  src = fetchurl {
    url = "https://github.com/ful1e5/Bibata_Cursor/releases/download/v${version}/Bibata-Modern-Classic.tar.xz";
    hash = "sha256-fTSVhk5bvvAvXnfedgspBZA7Y8cUlaeO9jBtGaO1Vtg=";
  };

  nativeBuildInputs = [ python3 ];

  dontConfigure = true;

  # Prune XCursor files to only the requested nominal sizes (dropping unused
  # 16..22 and 56..96px bitmaps, shrinking the package from 322 MiB to ~3.5 MiB).
  buildPhase = ''
    runHook preBuild

    python3 - "${sizesCsv}" <<'EOF'
    import glob
    import os
    import struct
    import sys

    keep = {int(s) for s in sys.argv[1].split(",") if s}
    CHUNK_COMMENT = 0xFFFE0001
    CHUNK_IMAGE = 0xFFFD0002

    for path in sorted(glob.glob("cursors/*")):
        if os.path.islink(path) or not os.path.isfile(path):
            continue
        with open(path, "rb") as f:
            data = f.read()

        magic, hlen, version, ntoc = struct.unpack_from("<4sIII", data, 0)
        if magic != b"Xcur":
            continue

        kept = []
        for i in range(ntoc):
            ctype, subtype, pos = struct.unpack_from("<III", data, hlen + i * 12)
            if ctype == CHUNK_IMAGE:
                if subtype not in keep:
                    continue
                chlen, _, _, _, w, h, _, _, _ = struct.unpack_from("<9I", data, pos)
                chunk = data[pos : pos + chlen + w * h * 4]
                kept.append((ctype, subtype, chunk))
            elif ctype == CHUNK_COMMENT:
                chlen, _, _, _, clen = struct.unpack_from("<5I", data, pos)
                chunk = data[pos : pos + chlen + clen]
                kept.append((ctype, subtype, chunk))
            else:
                raise ValueError(f"Unknown XCursor chunk type {ctype:#x} in {path}")

        if not kept:
            raise ValueError(f"No matching cursor sizes {sorted(keep)} in {path}")

        new_hlen = 16
        offset = new_hlen + len(kept) * 12
        out = bytearray()
        out += struct.pack("<4sIII", b"Xcur", new_hlen, version, len(kept))
        for ctype, subtype, chunk in kept:
            out += struct.pack("<III", ctype, subtype, offset)
            offset += len(chunk)
        for _, _, chunk in kept:
            out += chunk

        with open(path, "wb") as f:
            f.write(out)
    EOF

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -dm 0755 "$out/share/icons/Bibata-Modern-Classic"
    cp -a index.theme cursors "$out/share/icons/Bibata-Modern-Classic/"

    runHook postInstall
  '';

  meta = {
    description = "Bibata-Modern-Classic XCursor theme pruned to common HiDPI sizes";
    homepage = "https://github.com/ful1e5/Bibata_Cursor";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
