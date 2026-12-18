{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  runCommand,
  autoPatchelfHook,
  wrapGAppsHook3,
  cairo,
  gdk-pixbuf,
  glib,
  glib-networking,
  gsettings-desktop-schemas,
  gtk3,
  libsoup_3,
  webkitgtk_4_1,
  xorg-server,
  zlib,
  openssl,
  python3,
  rcodesign,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  inherit (stdenvNoCC.hostPlatform) isDarwin system;

  assets = {
    "aarch64-darwin" = "macos-universal";
    "aarch64-linux" = "linux-aarch64";
    "x86_64-linux" = "linux-x86_64";
  };

  srcFor =
    system:
    fetchurl {
      url = "https://github.com/porcupine-md/anoa-browser/releases/download/v${version}/anoa-${assets.${system}}.tar.gz";
      hash = hashes.${system};
    };

  team = "TVFQAT4MZP";
  codesignCheck = path: ''
    ${python3.interpreter} -I ${../../verify/codesign-check.py} ${../../verify/apple-root-ca.pem} ${team} ${path}
  '';
in
stdenvNoCC.mkDerivation {
  pname = "anoa";
  inherit version;
  src = srcFor system;
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # No rewriting or stripping the signed universal Mach-O.
  dontFixup = isDarwin;

  nativeBuildInputs = lib.optionals (!isDarwin) [
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = lib.optionals (!isDarwin) [
    cairo
    gdk-pixbuf
    glib
    glib-networking
    gsettings-desktop-schemas
    gtk3
    libsoup_3
    stdenv.cc.cc.lib
    webkitgtk_4_1
    zlib
  ];

  # Upstream launches Xvfb itself when running headless without a display.
  preFixup = lib.optionalString (!isDarwin) ''
    gappsWrapperArgs+=(--prefix PATH : ${lib.makeBinPath [ xorg-server ]})
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 anoa "$out/bin/anoa"
    install -Dm644 LICENSE "$out/share/licenses/anoa/LICENSE"
    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = lib.optionals isDarwin [
    openssl
    rcodesign
  ];
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/anoa" --version | grep -Fx "anoa ${version}"
  ''
  + lib.optionalString isDarwin (codesignCheck ''"$out/bin/anoa"'')
  + ''
    runHook postInstallCheck
  '';

  passthru = lib.optionalAttrs isDarwin {
    inherit team;
    codesign =
      runCommand "anoa-codesign-${version}"
        {
          nativeBuildInputs = [
            openssl
            rcodesign
          ];
        }
        (
          ''
            tar xzf ${srcFor "aarch64-darwin"} anoa
          ''
          + codesignCheck "anoa"
          + ''
            touch "$out"
          ''
        );
  };

  meta = {
    description = "Headless browser with CDP support using the system web engine";
    homepage = "https://github.com/porcupine-md/anoa-browser";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "anoa";
    platforms = builtins.attrNames hashes;
  };
}
