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
    mkdir -p "$out/Applications"
    cp -R "$bundle" "$out/Applications/"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    app="$out/Applications/Rex.app"
    ${python3.interpreter} ${../../../verify/check-app.py} "$app" "$version" "${build}" arm64
    test -x "$app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
    /usr/bin/codesign --verify --deep --strict "$app"
    # Superlogical, Inc. signs the published installer with this Developer ID team.
    /usr/bin/codesign --verify --strict \
      -R='anchor apple generic and identifier "com.superlogical.rex" and certificate leaf[subject.OU] = "AG92C3PT77" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$app"
    runHook postInstallCheck
  '';

  meta = {
    description = "Superlogical's native Rex terminal and multiplexer for macOS";
    homepage = "https://www.superlogical.com/rex";
    changelog = "https://www.superlogical.com/rex/changelog?platform=mac";
    license = lib.licenses.unfree;
    # The pinned disk image is native Apple Silicon and requires macOS 15.
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
