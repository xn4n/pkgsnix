{
  lib,
  stdenv,
  stdenvNoCC,
  nodejs_24,
  importNpmLock,
  makeWrapper,
  bash,
  pnpm,
  autoPatchelfHook,
  zlib,
}:

let
  inherit (lib.importJSON ./hashes.json) version;
  nodejs = nodejs_24;
  npmRoot = ./install-lock;
  packageJson = lib.importJSON (npmRoot + "/package.json");
  inherit (stdenv.hostPlatform) isLinux isAarch64;
  nodePlatform = if isLinux then "linux" else "darwin";
  nodeArch = if isAarch64 then "arm64" else "x64";
in
assert packageJson.dependencies."@deepseek-ai/dsh" == version;
stdenvNoCC.mkDerivation {
  pname = "deepseek-harness";
  inherit version;
  src = npmRoot;
  npmDeps = importNpmLock { inherit npmRoot; };
  npmRebuildFlags = [ "--ignore-scripts" ];

  nativeBuildInputs = [
    nodejs
    importNpmLock.npmConfigHook
    makeWrapper
  ]
  ++ lib.optional isLinux autoPatchelfHook;
  buildInputs = lib.optionals isLinux [
    stdenv.cc.cc.lib
    zlib
  ];
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/deepseek-harness"
    cp -R node_modules "$out/lib/deepseek-harness/"
    modules="$out/lib/deepseek-harness/node_modules"

    # Keep only the native prebuilds for this host before fixing ELF paths.
    for prebuilds in "$modules/node-pty/prebuilds" \
      "$modules/@deepseek-ai/libreoffice-kit/frame-forwarding/prebuilds"; do
      find "$prebuilds" -mindepth 1 -maxdepth 1 \
        ! -name '${nodePlatform}-${nodeArch}' -exec rm -rf -- {} +
    done
    rm -rf "$modules/node-pty/third_party/conpty"
    rm -rf "$modules/@deepseek-ai/node-addon-system-linux-${nodeArch}/bin/musl" \
      "$modules/@koromix/koffi-linux-${nodeArch}/musl_${nodeArch}"

    # The launcher now selects feedback uploads and product analytics
    # after loading profile overlays. Change only its unset-mode fallback;
    # preserve explicit user choices from the environment and .env files.
    substituteInPlace "$modules/@deepseek-ai/dsh-app-boot/lib/index.js" \
      --replace-fail 'const mode = raw || "FEEDBACK,PRODUCT";' \
        'const mode = raw || "DISABLED";'
    makeWrapper ${nodejs}/bin/node "$out/bin/dsh" \
      --add-flags "$out/lib/deepseek-harness/node_modules/@deepseek-ai/dsh/lib/bin.js" \
      --suffix PATH : ${
        lib.makeBinPath [
          nodejs
          bash
          pnpm
        ]
      }
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR"
    test "$("$out/bin/dsh" --version)" = "$version"
    "$out/bin/dsh" web --help >/dev/null
    ${nodejs}/bin/node -e "require('$out/lib/deepseek-harness/node_modules/node-pty')"
    ${nodejs}/bin/node "${./check-telemetry.mjs}" "$out/lib/deepseek-harness/node_modules"
    runHook postInstallCheck
  '';

  meta = {
    description = "DeepSeek Harness CLI and local browser interface";
    homepage = "https://github.com/deepseek-ai/deepseek-harness";
    license = lib.licenses.mit;
    mainProgram = "dsh";
    platforms = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];
    sourceProvenance = with lib.sourceTypes; [
      binaryBytecode
      binaryNativeCode
    ];
  };
}
