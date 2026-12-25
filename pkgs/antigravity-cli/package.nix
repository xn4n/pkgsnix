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
        # The command is the first argument that is neither a flag nor the
        # value of one. Flags take one dash or two.
        skip=
        for arg in "$@"; do
          if [ -n "$skip" ]; then skip=; continue; fi
          case $arg in
            -*=*) ;;
            -*)
              case "''${arg#-}" in
                add-dir|-add-dir|agent|-agent|conversation|-conversation|effort|-effort|\
                hub-port|-hub-port|i|-i|input-format|-input-format|json-schema|-json-schema|\
                log-file|-log-file|mode|-mode|model|-model|output-format|-output-format|\
                p|-p|print|-print|print-timeout|-print-timeout|project|-project|\
                prompt|-prompt|prompt-interactive|-prompt-interactive|r|-r|\
                resume|-resume|settings|-settings) skip=1 ;;
              esac
              ;;
            install|update)
              echo "Antigravity CLI is installed and updated through Nix." >&2
              exit 1
              ;;
            *) break ;;
          esac
        done
      ''}
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR"
    test "$("$out/bin/agy" --version)" = "$version"
    # --help, so that a command the guard misses changes nothing.
    for args in "install" "update" "--continue update" "--mode plan update" "-log-file x install" "-- update"; do
      # shellcheck disable=SC2086 # one command per word list
      if "$out/bin/agy" $args --help > guard.log 2>&1; then
        echo "agy $args was not refused" >&2
        exit 1
      fi
      grep -q 'updated through Nix' guard.log
    done
    # A prompt that is the word itself is not the command.
    "$out/bin/agy" -p update --help > prompt.log 2>&1 || true
    ! grep -q 'updated through Nix' prompt.log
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
