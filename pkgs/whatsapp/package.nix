{
  lib,
  python3,
  stdenvNoCC,
  fetchurl,
  runCommand,
  unzip,
  openssl,
  rcodesign,
}:
let
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version;

  src = fetchurl {
    inherit (sources) url;
    name = "whatsapp-${version}-${sources.build}.zip";
    hash = sources.hashes."WhatsApp.app.zip";
  };

  # WhatsApp Inc.'s Apple Developer ID team, which signs WhatsApp.app.
  team = "57T9237FN3";
  codesignCheck = app: ''
    ${python3.interpreter} -I ${../../verify/codesign-check.py} ${../../verify/apple-root-ca.pem} ${team} ${app}
  '';
in
stdenvNoCC.mkDerivation {
  pname = "whatsapp";
  inherit version src;

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Keep the upstream signed bundle intact, including nested frameworks.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -R "WhatsApp.app" "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "WhatsApp.app";
      executable = "Contents/MacOS/WhatsApp";
      launcher = "$out/bin/whatsapp";
    }}
    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    openssl
    rcodesign
  ];
  installCheckPhase = ''
    runHook preInstallCheck
    ${python3.interpreter} ${../../verify/check-app.py} "$out/Applications/WhatsApp.app" \
      "$version" "${sources.build}" arm64
  ''
  + codesignCheck ''"$out/Applications/WhatsApp.app"''
  + ''
    runHook postInstallCheck
  '';

  # The seal checked on any system: checks.<linux> runs it, so an update is
  # checked before it reaches a Mac.
  passthru = {
    inherit team;
    codesign =
      runCommand "whatsapp-codesign-${version}"
        {
          nativeBuildInputs = [
            openssl
            rcodesign
            unzip
          ];
        }
        (
          ''
            unzip -q ${src}
          ''
          + codesignCheck "WhatsApp.app"
          + ''
            touch "$out"
          ''
        );
  };

  meta = {
    description = "WhatsApp native macOS messenger from the official prebuilt app bundle";
    homepage = "https://www.whatsapp.com/";
    license = lib.licenses.unfree;
    mainProgram = "whatsapp";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
