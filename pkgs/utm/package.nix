{
  lib,
  python3,
  stdenvNoCC,
  fetchurl,
  runCommand,
  undmg,
  openssl,
  rcodesign,
}:

let
  # Version and hash live in hashes.json so update.sh can rewrite them.
  sources = lib.importJSON ./hashes.json;
  # version is upstream's release (5.0.9-2 for a re-release), appVersion the
  # app's own (5.0.9); update.sh writes both.
  inherit (sources) version hashes;
  appVersion = sources.appVersion or version;

  # Turing Software, LLC's Apple Developer ID team, which signs UTM.app.
  team = "WDNLXAD4W8";
  codesignCheck = app: ''
    ${python3.interpreter} -I ${../../verify/codesign-check.py} ${../../verify/apple-root-ca.pem} ${team} ${app}
  '';

  src = fetchurl {
    url = "https://github.com/utmapp/UTM/releases/download/v${version}/UTM.dmg";
    hash = hashes."UTM.dmg";
  };
in
stdenvNoCC.mkDerivation {
  pname = "utm";
  inherit version src;

  # Upstream's signed, notarized universal UTM.app; nothing is compiled.

  nativeBuildInputs = [ undmg ];
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # Stripping or patching would break the bundle's code signature.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -R UTM.app "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "UTM.app";
      executable = "Contents/MacOS/UTM";
      launcher = "$out/bin/UTM";
    }}
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "UTM.app";
      executable = "Contents/MacOS/utmctl";
      launcher = "$out/bin/utmctl";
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
    ${python3.interpreter} ${../../verify/check-app.py} "$out/Applications/UTM.app" "${appVersion}"
  ''
  + codesignCheck ''"$out/Applications/UTM.app"''
  + ''
    runHook postInstallCheck
  '';

  # The seal checked on any system: checks.<linux> runs it, so an update is
  # checked before it reaches a Mac.
  passthru = {
    inherit team;
    codesign =
      runCommand "utm-codesign-${version}"
        {
          nativeBuildInputs = [
            openssl
            rcodesign
            undmg
          ];
        }
        (
          ''
            undmg ${src}
          ''
          + codesignCheck "UTM.app"
          + ''
            touch "$out"
          ''
        );
  };

  meta = {
    description = "Virtual machine host for macOS based on QEMU and Virtualization.framework (upstream UTM.app)";
    homepage = "https://mac.getutm.app/";
    changelog = "https://github.com/utmapp/UTM/releases/tag/v${version}";
    license = lib.licenses.asl20;
    mainProgram = "utmctl";
    # Universal binary; macOS 12 or later.
    platforms = lib.platforms.darwin;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
