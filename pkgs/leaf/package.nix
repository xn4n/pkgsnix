{
  lib,
  stdenvNoCC,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  installShellFiles,
  git,
  xdg-utils,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  inherit (stdenvNoCC.hostPlatform) system isLinux;
  assets = {
    aarch64-darwin = "leaf-macos-arm64";
    aarch64-linux = "leaf-linux-arm64";
    x86_64-linux = "leaf-linux-x86_64";
  };
in
stdenvNoCC.mkDerivation {
  pname = "leaf";
  inherit version;

  src = fetchurl {
    url = "https://github.com/RivoLink/leaf/releases/download/${version}/${assets.${system}}";
    hash = hashes.${system};
  };

  dontUnpack = true;
  dontStrip = true;
  # Leave upstream's Mach-O unchanged; Linux needs its Nix loader.
  dontFixup = !isLinux;
  nativeBuildInputs = [
    makeWrapper
    installShellFiles
  ]
  ++ lib.optional isLinux autoPatchelfHook;
  buildInputs = lib.optional isLinux stdenv.cc.cc.lib;

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/libexec/leaf"
    makeWrapper "$out/libexec/leaf" "$out/bin/leaf" \
      --suffix PATH : ${lib.makeBinPath ([ git ] ++ lib.optional isLinux xdg-utils)} \
      --run ${lib.escapeShellArg ''
        # Updates are managed by Nix, not the upstream self-updater.
        for arg in "$@"; do
          case "$arg" in
            --) break ;;
            --update)
              echo "leaf: installed through Nix; update the flake input instead" >&2
              exit 1
              ;;
          esac
        done
      ''}
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR"
    test "$("$out/bin/leaf" --version)" = "leaf $version"
    # autoPatchelfHook runs in postFixupHooks, after postFixup.
    # Generate completions only once the installed binary can run.
    "$out/bin/leaf" --auto-complete bash:dump > leaf.bash
    "$out/bin/leaf" --auto-complete zsh:dump > leaf.zsh
    "$out/bin/leaf" --auto-complete fish:dump > leaf.fish
    installShellCompletion --cmd leaf \
      --bash leaf.bash \
      --zsh leaf.zsh \
      --fish leaf.fish
    printf '# Hello Leaf\n' | "$out/bin/leaf" --inline plain > preview.txt
    grep -Fq 'Hello Leaf' preview.txt
    if "$out/bin/leaf" --update > update.txt 2>&1; then
      exit 1
    fi
    grep -Fq 'installed through Nix' update.txt
    runHook postInstallCheck
  '';

  meta = {
    description = "Terminal Markdown previewer with a GUI-like experience";
    homepage = "https://leaf.rivolink.mg";
    changelog = "https://github.com/RivoLink/leaf/releases/tag/${version}";
    license = lib.licenses.mit;
    mainProgram = "leaf";
    platforms = builtins.attrNames assets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
