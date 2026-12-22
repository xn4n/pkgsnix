{
  lib,
  stdenvNoCC,
  fetchurl,
  python313,
}:

let
  rev = "1fb164cf39028047781f72ac3bb1e5a691c1dcb0";
  base = "https://raw.githubusercontent.com/VictorTaelin/OptMem/${rev}";
  tests = fetchurl {
    url = "${base}/test.py";
    hash = "sha256-BhEYI+Ssv9pztWQgj0npieztcaQEB2IEG/EYBNu6fi4=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "optmem";
  version = "0-unstable-2026-07-31";

  src = fetchurl {
    url = "${base}/memo";
    hash = "sha256-PcEg0BvjEV72Jn6rQQPnkJ/IMNYie1SfIJkbqZnun/s=";
  };

  dontUnpack = true;
  nativeBuildInputs = [ python313 ];

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/memo"
    substituteInPlace "$out/bin/memo" --replace-fail "#!/usr/bin/env python3" "#!${python313}/bin/python3"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    "$out/bin/memo" init >/dev/null
    "$out/bin/memo" wake >/dev/null
    cp "$out/bin/memo" memo
    cp ${tests} test.py
    python3 test.py
    runHook postInstallCheck
  '';

  meta = {
    description = "Append-only memory with hierarchical summaries for AI agents";
    homepage = "https://github.com/VictorTaelin/OptMem";
    license = lib.licenses.unfree;
    mainProgram = "memo";
    platforms = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-darwin"
      "x86_64-linux"
    ];
  };
}
