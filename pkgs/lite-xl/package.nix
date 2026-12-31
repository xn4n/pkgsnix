{
  lib,
  python3,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:

let
  # Version and hash live in hashes.json so update.sh can rewrite them.
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version hashes;
in
stdenvNoCC.mkDerivation {
  pname = "lite-xl";
  inherit version;

  # Upstream's "addons" release: the same core as nixpkgs' lite-xl plus ~100
  # pure-Lua language plugins (Nix, Go, Rust, TOML, YAML, ...) and ~50 colour
  # schemes. Unlike nixpkgs' build it is a real Lite XL.app bundle.
  src = fetchurl {
    url = "https://github.com/lite-xl/lite-xl/releases/download/v${version}/lite-xl-v${version}-addons-macos-arm64.dmg";
    hash = hashes."macos-arm64.dmg";
  };

  nativeBuildInputs = [ _7zz ];
  sourceRoot = ".";

  # The 2.1.9 DMG contains a raw HFS+ volume that undmg cannot read.
  # 7zz preserves the upstream bundle and Unix executable modes, without
  # mounting the image. Handle either the old or new volume layout.
  unpackPhase = ''
    runHook preUnpack
    7zz x -y "$src" 'Lite XL.app/*' 'Lite XL/Lite XL.app/*'
    if [[ ! -d "Lite XL.app" && -d "Lite XL/Lite XL.app" ]]; then
      mv "Lite XL/Lite XL.app" .
    fi
    test -d "Lite XL.app"
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;
  # The bundle is ad-hoc signed upstream; stripping or patching would break it.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -R "Lite XL.app" "$out/Applications/"
    # Exec the bundle's binary by full path: it finds its data dir relative to
    # itself, which a plain symlink in bin/ could break.
    cat > "$out/bin/lite-xl" <<SH
    #!/bin/sh
    exec "$out/Applications/Lite XL.app/Contents/MacOS/lite-xl" "\$@"
    SH
    chmod +x "$out/bin/lite-xl"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    ${python3.interpreter} ${../../verify/check-app.py} "$out/Applications/Lite XL.app" "$version" "" arm64
    runHook postInstallCheck
  '';

  meta = {
    description = "Lightweight text editor written in Lua, upstream addons build (Lite XL.app)";
    homepage = "https://lite-xl.com/";
    license = lib.licenses.mit;
    mainProgram = "lite-xl";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
