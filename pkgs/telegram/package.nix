{
  lib,
  python3,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:

let
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version;
in
stdenvNoCC.mkDerivation {
  pname = "telegram";
  inherit version;

  src = fetchurl {
    url = "https://github.com/telegramdesktop/tdesktop/releases/download/v${version}/td-setup-mac-${version}.dmg";
    hash = sources.hashes.aarch64-darwin;
  };

  nativeBuildInputs = [ _7zz ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Keep the signed bundle intact.
  dontFixup = true;

  unpackPhase = ''
    runHook preUnpack
    # Do not turn HFS+ extended attributes into unsigned sidecar files.
    7zz x -sns- "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    bundle="$(find . -maxdepth 2 -type d -name Telegram.app -print -quit)"
    test -n "$bundle"
    mkdir -p "$out/Applications" "$out/bin"
    cp -R "$bundle" "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "Telegram.app";
      executable = "Contents/MacOS/Telegram";
      launcher = "$out/bin/telegram";
    }}
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    app="$out/Applications/Telegram.app"
    ${python3.interpreter} ${../../verify/check-app.py} "$app" "$version" "$version" arm64
    /usr/bin/codesign --verify --deep --strict "$app"
    /usr/bin/codesign --verify --strict \
      -R='anchor apple generic and identifier "com.tdesktop.Telegram" and certificate leaf[subject.OU] = "C67CF9S4VU" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$app"
    runHook postInstallCheck
  '';

  meta = {
    description = "Official Telegram Desktop (Qt) for macOS";
    homepage = "https://desktop.telegram.org/";
    license = lib.licenses.gpl3Only;
    mainProgram = "telegram";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
