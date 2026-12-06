{
  lib,
  stdenvNoCC,
  fetchurl,
  runCommand,
  unzip,
  openssl,
  python3,
  rcodesign,
  buildEnv,
  codex,
}:

let
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version;

  src = fetchurl {
    inherit (sources) url;
    name = "chatgpt-${version}.zip";
    hash = sources.hashes."ChatGPT.zip";
  };

  # OpenAI's Developer ID team, also pinned by the upstream Codex CLI.
  team = "2DC432GLL2";
  codesignCheck = app: ''
    ${python3.interpreter} -I ${../../verify/codesign-check.py} ${../../verify/apple-root-ca.pem} ${team} ${app}
  '';
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "chatgpt";
  inherit version src;

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Preserve upstream's signed bundle, including its helpers and frameworks.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -R ChatGPT.app "$out/Applications/"
    ${import ../../lib/app-copy-launcher.nix {
      bundle = "ChatGPT.app";
      executable = "Contents/MacOS/ChatGPT";
      launcher = "$out/bin/chatgpt";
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
    test -x "$out/bin/chatgpt"
    # The desktop app must never export a competing Codex CLI on PATH.
    test ! -e "$out/bin/codex"
    test ! -L "$out/bin/codex"
    test -x "$out/Applications/ChatGPT.app/Contents/MacOS/ChatGPT"
    ${python3.interpreter} ${../../verify/check-app.py} "$out/Applications/ChatGPT.app" \
      "$version" "" arm64
  ''
  + codesignCheck "$out/Applications/ChatGPT.app"
  + ''
    runHook postInstallCheck
  '';

  passthru = {
    inherit team;
    # A separate, opt-in test: Codex updates never depend on ChatGPT.
    tests.coexistence = import ./tests.nix {
      inherit
        buildEnv
        codex
        python3
        runCommand
        ;
      chatgpt = finalAttrs.finalPackage;
    };
    codesign =
      runCommand "chatgpt-codesign-${version}"
        {
          nativeBuildInputs = [
            openssl
            rcodesign
            unzip
          ];
        }
        (
          ''
            unzip -q ${src}
          ''
          + codesignCheck "ChatGPT.app"
          + ''
            touch "$out"
          ''
        );
  };

  meta = {
    description = "OpenAI ChatGPT desktop app (Chat, Work and Codex)";
    homepage = "https://chatgpt.com/";
    license = lib.licenses.unfree;
    mainProgram = "chatgpt";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
