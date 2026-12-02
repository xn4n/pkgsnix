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
  pname = "openmononerd";
  inherit version;

  src = fetchurl {
    url = "https://github.com/anomalyco/openmono/releases/download/v${version}/OpenMonoNerd-${version}.zip";
    inherit hash;
  };

  nativeBuildInputs = [ unzip ];
  nativeInstallCheckInputs = [ fontconfig ];
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 -t "$out/share/fonts/truetype/openmononerd" ttf/*.ttf
    install -Dm644 OFL.txt "$out/share/licenses/openmononerd/OFL.txt"
    cp -r licenses "$out/share/licenses/openmononerd/glyphs"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export XDG_CACHE_HOME="$TMPDIR/openmononerd-cache"
    for font in "$out"/share/fonts/truetype/openmononerd/*.ttf; do
      fc-scan "$font" >/dev/null
    done
    test "$(fc-scan --format '%{family}' "$out/share/fonts/truetype/openmononerd/OpenMonoNerd-Regular.ttf")" = "OpenMono Nerd"
    runHook postInstallCheck
  '';

  meta = {
    description = "OpenMono monospace font with Nerd Fonts glyphs";
    homepage = "https://openmono.com/";
    license = lib.licenses.ofl;
    platforms = lib.platforms.unix;
  };
}
