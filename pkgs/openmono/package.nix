{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  fontconfig,
  nerd ? false,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  variant = if nerd then "OpenMonoNerd" else "OpenMono";
  family = if nerd then "OpenMono Nerd" else "OpenMono";
in
stdenvNoCC.mkDerivation {
  pname = if nerd then "openmononerd" else "openmono";
  inherit version;

  src = fetchurl {
    url = "https://github.com/anomalyco/openmono/releases/download/v${version}/${variant}-${version}.zip";
    hash = hashes.${variant};
  };

  nativeBuildInputs = [ unzip ];
  nativeInstallCheckInputs = [ fontconfig ];
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 -t "$out/share/fonts/truetype/openmono" ttf/*.ttf
    install -Dm644 OFL.txt "$out/share/licenses/openmono/OFL.txt"
  ''
  + lib.optionalString nerd ''
    cp -r licenses "$out/share/licenses/openmono/glyphs"
  ''
  + ''
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export XDG_CACHE_HOME="$TMPDIR/openmono-cache"
    for font in "$out"/share/fonts/truetype/openmono/*.ttf; do
      fc-scan "$font" >/dev/null
    done
    test "$(fc-scan --format '%{family}' "$out/share/fonts/truetype/openmono/${variant}-Regular.ttf")" = "${family}"
    runHook postInstallCheck
  '';

  meta = {
    description = "${family} monospace font family designed for code";
    homepage = "https://openmono.com/";
    license = lib.licenses.ofl;
    platforms = lib.platforms.unix;
  };
}
