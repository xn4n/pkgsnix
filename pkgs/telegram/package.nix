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
    name = "telegram-${version}-${sources.build}.zip";
    hash = sources.hashes."Telegram.app.zip";
  };

  # Telegram Messenger LLP's Apple Developer ID team, which signs Telegram.app.
  team = "6N38VWS5BX";
  codesignCheck = app: ''
    ${python3.interpreter} -I ${../../verify/codesign-check.py} ${../../verify/apple-root-ca.pem} ${team} ${app}
  '';
in
stdenvNoCC.mkDerivation {
  pname = "telegram";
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
    cp -R "Telegram.app" "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "Telegram.app";
      executable = "Contents/MacOS/Telegram";
      launcher = "$out/bin/telegram";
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
    ${python3.interpreter} ${../../verify/check-app.py} "$out/Applications/Telegram.app" \
      "$version" "${sources.build}" arm64
  ''
  + codesignCheck ''"$out/Applications/Telegram.app"''
  + ''
    runHook postInstallCheck
  '';

  # The seal checked on any system: checks.<linux> runs it, so an update is
  # checked before it reaches a Mac.
  passthru = {
    inherit team;
    codesign =
      runCommand "telegram-codesign-${version}"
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
          + codesignCheck "Telegram.app"
          + ''
            touch "$out"
          ''
        );
  };

  meta = {
    description = "Telegram native macOS messenger from the official prebuilt app bundle";
    homepage = "https://macos.telegram.org/";
    license = lib.licenses.gpl2Only;
    mainProgram = "telegram";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
