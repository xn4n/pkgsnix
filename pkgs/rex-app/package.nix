{
  lib,
  stdenvNoCC,
  fetchurl,
  fetchzip,
  ncurses,
  python3,
  _7zz,
}:

let
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version build;
  support = lib.importJSON ../rex-server/hashes.json;
  flake = fetchzip { inherit (support.flake) url hash; };
  serverPath = "Contents/Helpers/Rex Server.rex/Contents/MacOS/rex";
in
stdenvNoCC.mkDerivation {
  pname = "rex-app";
  inherit version;

  src = fetchurl {
    inherit (sources) url;
    hash = sources.hashes.aarch64-darwin;
  };

  nativeBuildInputs = [ _7zz ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Keep the signed bundle, including the embedded server, unchanged.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    bundle="$(find . -maxdepth 2 -type d -name Rex.app -print -quit)"
    test -n "$bundle"
    mkdir -p "$out/Applications" "$out/bin"
    cp -R "$bundle" "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "Rex.app";
      executable = serverPath;
      launcher = "$out/bin/rex";
    }}
    for name in x/xterm-rex 78/xterm-rex r/rex 72/rex; do
      install -Dm644 ${flake}/xterm-rex.bin "$out/share/terminfo/$name"
    done
    install -Dm644 ${flake}/50-rex.conf "$out/share/rex/ssh_config.d/50-rex.conf"
    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ ncurses ];
  installCheckPhase = ''
    runHook preInstallCheck
    app="$out/Applications/Rex.app"
    ${python3.interpreter} ${../../verify/check-app.py} "$app" "$version" "${build}" arm64
    test -x "$app/${serverPath}"
    export HOME="$TMPDIR/rex-home"
    mkdir -p "$HOME"
    "$app/${serverPath}" version > bundled-version
    "$out/bin/rex" version > cli-version
    cmp bundled-version cli-version
    cat cli-version
    test "$(ls -1 "$out/bin")" = rex
    TERMINFO_DIRS="$out/share/terminfo" infocmp -1 xterm-rex >/dev/null
    TERMINFO_DIRS="$out/share/terminfo" infocmp -1 rex >/dev/null
    grep -q '^Match exec' "$out/share/rex/ssh_config.d/50-rex.conf"

    /usr/bin/codesign --verify --deep --strict "$app"
    # Superlogical, Inc. signs the published installer with this Developer ID team.
    /usr/bin/codesign --verify --strict \
      -R='anchor apple generic and identifier "com.superlogical.rex" and certificate leaf[subject.OU] = "AG92C3PT77" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$app"
    runHook postInstallCheck
  '';

  passthru = { inherit flake; };

  meta = {
    description = "Superlogical's native Rex terminal and multiplexer for macOS";
    homepage = "https://www.superlogical.com/rex";
    changelog = "https://www.superlogical.com/rex/changelog?platform=mac";
    license = lib.licenses.unfree;
    mainProgram = "rex";
    # The pinned disk image is native Apple Silicon and requires macOS 15.
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
