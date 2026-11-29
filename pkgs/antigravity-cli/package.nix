{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  patchelf,
  makeWrapper,
}:

let
  inherit (lib.importJSON ./hashes.json) version sources;
  inherit (stdenv.hostPlatform) system isLinux;
in
stdenvNoCC.mkDerivation {
  pname = "antigravity-cli";
  inherit version;
  src = fetchurl sources.${system};

  nativeBuildInputs = [ makeWrapper ] ++ lib.optional isLinux patchelf;
  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  # Preserve the upstream Mach-O signature.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/libexec"
    tar -xzf "$src" -C "$out/libexec" antigravity
    mv "$out/libexec/antigravity" "$out/libexec/agy"
  ''
  + lib.optionalString isLinux ''
    patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$out/libexec/agy"
  ''
  + ''
    makeWrapper "$out/libexec/agy" "$out/bin/agy" \
      --set AGY_CLI_DISABLE_AUTO_UPDATE true \
      --run ${lib.escapeShellArg ''
        case "''${1-}" in
          install|update)
            echo "Antigravity CLI is installed and updated through Nix." >&2
            exit 1
            ;;
        esac
      ''}
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR"
    test "$("$out/bin/agy" --version)" = "$version"
    runHook postInstallCheck
  '';

  meta = {
    description = "Google Antigravity terminal client";
    homepage = "https://antigravity.google/product/antigravity-cli/";
    license = lib.licenses.unfree;
    mainProgram = "agy";
    platforms = builtins.attrNames sources;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
