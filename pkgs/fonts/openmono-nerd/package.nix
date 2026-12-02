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
  pname = "openmono-nerd";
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
    install -Dm644 -t "$out/share/fonts/truetype/openmono-nerd" ttf/*.ttf
    install -Dm644 OFL.txt "$out/share/licenses/openmono-nerd/OFL.txt"
    cp -r licenses "$out/share/licenses/openmono-nerd/glyphs"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export XDG_CACHE_HOME="$TMPDIR/openmono-nerd-cache"
    for font in "$out"/share/fonts/truetype/openmono-nerd/*.ttf; do
      fc-scan "$font" >/dev/null
    done
    test "$(fc-scan --format '%{family}' "$out/share/fonts/truetype/openmono-nerd/OpenMonoNerd-Regular.ttf")" = "OpenMono Nerd"
    cp -r licenses "$out/share/licenses/openmono-nerd/glyphs"
    runHook postInstallCheck
  '';

  meta = {
    description = "OpenMono monospace font with Nerd Fonts glyphs";
    homepage = "https://openmono.com/";
    license = lib.licenses.ofl;
    platforms = lib.platforms.unix;
  };
}
