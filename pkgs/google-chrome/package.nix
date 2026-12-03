{
  lib,
  python3,
  stdenvNoCC,
  fetchurl,
  runCommand,
  undmg,
  _7zz,
  openssl,
  rcodesign,
}:

let
  # Version, URL and hash live in hashes.json so update.sh can rewrite them.
  # The URL carries an id from Google's update server that can't be derived
  # from the version, so it is pinned too.
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version url hashes;

  # Google LLC's Apple Developer ID team, which signs Google Chrome.app.
  team = "EQHXZ8M8AV";
  codesignCheck = app: ''
    ${python3.interpreter} -I ${../../verify/codesign-check.py} ${../../verify/apple-root-ca.pem} ${team} ${app}
  '';

  src = fetchurl {
    inherit url;
    hash = hashes."GoogleChrome.dmg";
  };
in
stdenvNoCC.mkDerivation {
  pname = "google-chrome";
  inherit version src;

  # Google's signed, notarized universal Google Chrome.app; nothing is compiled.

  nativeBuildInputs = [ undmg ];
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # Stripping or patching would break the bundle's code signature.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -R "Google Chrome.app" "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "Google Chrome.app";
      executable = "Contents/MacOS/Google Chrome";
      launcher = "$out/bin/google-chrome";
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
    ${python3.interpreter} ${../../verify/check-app.py} "$out/Applications/Google Chrome.app" "$version"
  ''
  + codesignCheck ''"$out/Applications/Google Chrome.app"''
  + ''
    runHook postInstallCheck
  '';

  # The seal checked on any system: checks.<linux> runs it, so an update is
  # checked before it reaches a Mac.
  passthru = {
    inherit team;
    codesign =
      runCommand "google-chrome-codesign-${version}"
        {
          nativeBuildInputs = [
            openssl
            rcodesign
            _7zz
          ];
        }
        (
          import ../../lib/unpack-dmg-app.nix {
            inherit lib;
            src = src;
            bundle = "Google Chrome.app";
          }
          + codesignCheck ''"$dmgApp"''
          + ''
            touch "$out"
          ''
        );
  };

  meta = {
    description = "Google Chrome web browser, latest Stable channel release (upstream Google Chrome.app)";
    homepage = "https://www.google.com/chrome/";
    changelog = "https://chromereleases.googleblog.com/";
    license = lib.licenses.unfree;
    mainProgram = "google-chrome";
    # Universal binary. On Linux use nixpkgs' google-chrome.
    platforms = lib.platforms.darwin;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
