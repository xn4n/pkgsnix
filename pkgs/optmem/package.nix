{
  lib,
  stdenvNoCC,
  fetchurl,
  python313,
}:

let
  pin = lib.importJSON ./hashes.json;
  base = "https://raw.githubusercontent.com/VictorTaelin/OptMem/${pin.rev}";
  tests = fetchurl {
    url = "${base}/test.py";
    hash = pin.hashes.test;
  };
in
stdenvNoCC.mkDerivation {
  pname = "optmem";
  inherit (pin) version;

  src = fetchurl {
    url = "${base}/memo";
    hash = pin.hashes.memo;
  };

  dontUnpack = true;
  nativeBuildInputs = [ python313 ];

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/memo"
    # The setup block that `memo init` prints names the tool by its own path,
    # which in the store changes with every update: name the command instead
    # while one is on PATH. Without it the full path stays, as every printed
    # command has to run (checked by upstream's tests).
    substituteInPlace "$out/bin/memo" \
      --replace-fail "#!/usr/bin/env python3" "#!${python313}/bin/python3" \
      --replace-fail 'ME = pretty(__file__)' 'ME = "memo" if __import__("shutil").which("memo") else pretty(__file__)'
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    PATH="$out/bin:$PATH" "$out/bin/memo" init >setup
    ! grep -F /nix/store setup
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
