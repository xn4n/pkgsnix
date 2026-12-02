{
  lib,
  stdenvNoCC,
  fetchurl,
  runCommand,
  unzip,
  openssl,
  python3,
  rcodesign,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  archive = "Tinycast-${version}.zip";
  src = fetchurl {
    url = "https://github.com/abue-ammar/tinycast/releases/download/v${version}/${archive}";
    hash = hashes."Tinycast.zip";
  };

  # Developer ID team from upstream's release workflow.
  teamId = "J656U8XZ93";
  codesignCheck = app: ''
    ${python3.interpreter} -I ${../../verify/codesign-check.py} ${../../verify/apple-root-ca.pem} ${teamId} ${app}
  '';
in
stdenvNoCC.mkDerivation {
  pname = "tinycast";
  inherit version src;

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Keep the signed application and its helpers intact.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -R Tinycast.app "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "Tinycast.app";
      executable = "Contents/MacOS/Tinycast";
      launcher = "$out/bin/tinycast";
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
    ${python3.interpreter} ${../../verify/check-app.py} "$out/Applications/Tinycast.app" "$version" "" arm64
  ''
  + codesignCheck "$out/Applications/Tinycast.app"
  + ''
    runHook postInstallCheck
  '';

  passthru.codesign =
    runCommand "tinycast-codesign-${version}"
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
        + codesignCheck "Tinycast.app"
        + ''
          touch "$out"
        ''
      );

  meta = {
    description = "Native macOS launcher with hotkeys, clipboard history and window management";
    homepage = "https://tinycast.dev/";
    changelog = "https://github.com/abue-ammar/tinycast/releases/tag/v${version}";
    license = lib.licenses.agpl3Plus;
    mainProgram = "tinycast";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
