{
  lib,
  stdenvNoCC,
  fetchurl,
  python3,
  _7zz,
}:

let
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version build;
in
stdenvNoCC.mkDerivation {
  pname = "dictator";
  inherit version;

  src = fetchurl {
    inherit (sources) url;
    hash = sources.hashes.aarch64-darwin;
  };

  nativeBuildInputs = [ _7zz ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Telegram's signing identity and entitlements are needed for pairing.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    bundle="$(find . -maxdepth 2 -type d -name Dictator.app -print -quit)"
    test -n "$bundle"
    mkdir -p "$out/Applications"
    cp -R "$bundle" "$out/Applications/"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    app="$out/Applications/Dictator.app"
    ${python3.interpreter} ${../../verify/check-app.py} "$app" "$version" "${build}" arm64
    /usr/bin/codesign --verify --deep --strict "$app"
    /usr/bin/codesign --verify --strict \
      -R='anchor apple generic and identifier "org.telegram.agent-harness" and certificate leaf[subject.OU] = "6N38VWS5BX" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$app"
    runHook postInstallCheck
  '';

  meta = {
    description = "Telegram's Dictator companion for macOS";
    homepage = "https://macos.telegram.org/dictator/";
    license = lib.licenses.unfree;
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
