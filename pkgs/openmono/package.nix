{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  fontconfig,
}:

let
  inherit (lib.importJSON ./hashes.json) version hash;
in
stdenvNoCC.mkDerivation {
  pname = "openmono";
  inherit version;

  src = fetchurl {
    url = "https://github.com/anomalyco/openmono/releases/download/v${version}/OpenMono-${version}.zip";
    inherit hash;
  };

  nativeBuildInputs = [ unzip ];
  nativeInstallCheckInputs = [ fontconfig ];
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 -t "$out/share/fonts/truetype/openmono" ttf/*.ttf
    install -Dm644 OFL.txt "$out/share/licenses/openmono/OFL.txt"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export XDG_CACHE_HOME="$TMPDIR/openmono-cache"
    for font in "$out"/share/fonts/truetype/openmono/*.ttf; do
      fc-scan "$font" >/dev/null
    done
    test "$(fc-scan --format '%{family}' "$out/share/fonts/truetype/openmono/OpenMono-Regular.ttf")" = OpenMono
    runHook postInstallCheck
  '';

  meta = {
    description = "Monospace font family designed for code";
    homepage = "https://openmono.com/";
    license = lib.licenses.ofl;
    platforms = lib.platforms.unix;
  };
}
