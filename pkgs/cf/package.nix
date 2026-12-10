{
  lib,
  stdenvNoCC,
  stdenv,
  nodejs-24-lts,
  importNpmLock,
  makeWrapper,
  patchelf,
  libgcc,
  python3,
}:

let
  nodejs = nodejs-24-lts;
  inherit (lib.importJSON ./hashes.json) version;
  npmRoot = ./install-lock;
  packageJson = lib.importJSON (npmRoot + "/package.json");
  isLinux = stdenv.hostPlatform.isLinux;
  workerdPlatform = if stdenv.hostPlatform.isAarch64 then "linux-arm64" else "linux-64";
  cxxPath = lib.makeLibraryPath [
    stdenv.cc.cc.lib
    libgcc
  ];
in
assert packageJson.dependencies.cf == version;
stdenvNoCC.mkDerivation {
  pname = "cf";
  inherit version;
  src = npmRoot;

  npmDeps = importNpmLock { inherit npmRoot; };
  npmRebuildFlags = [ "--ignore-scripts" ];
  nativeBuildInputs = [
    nodejs
    importNpmLock.npmConfigHook
    makeWrapper
    python3
  ]
  ++ lib.optional isLinux patchelf;

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/cf" "$out/bin"
    cp -R node_modules "$out/lib/cf/"
    chmod -R u+w "$out/lib/cf/node_modules/cf"
    python3 ${./nix-policy.py} "$out/lib/cf/node_modules/cf"

    ${lib.optionalString isLinux ''
      # Only workerd is an executable with a host interpreter. Leave Sharp
      # and its bundled libvips byte-for-byte intact, including their
      # relative library paths, and supply the Nix C++ runtime to Node.
      patchelf --set-interpreter "${stdenv.cc.bintools.dynamicLinker}" \
        --set-rpath "${lib.makeLibraryPath [ stdenv.cc.libc ]}" \
        "$out/lib/cf/node_modules/@cloudflare/workerd-${workerdPlatform}/bin/workerd"
    ''}

    makeWrapper ${nodejs}/bin/node "$out/bin/cf" \
      --add-flags "$out/lib/cf/node_modules/cf/bin/cf" \
      --prefix PATH : ${lib.makeBinPath [ nodejs ]} \
      --set-default CLOUDFLARE_DEPENDENCIES_INSTRUMENTATION false ${lib.optionalString isLinux "--prefix LD_LIBRARY_PATH : ${cxxPath}"}
    ln -s cf "$out/bin/cloudflare"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR/cf-home"
    export XDG_CONFIG_HOME="$HOME/.config"
    mkdir -p "$HOME"
    test "$("$out/bin/cf" --version)" = "$version"
    test "$("$out/bin/cloudflare" --version)" = "$version"
    "$out/bin/cf" schema zones list > schema
    grep -q '/zones' schema
    "$out/bin/cf" cli telemetry status > telemetry
    grep -qi disabled telemetry
    if "$out/bin/cf" --quiet self-update > update.log 2>&1; then
      exit 1
    fi
    grep -q 'managed through Nix' update.log
    (
      cd "$out/lib/cf"
      ${lib.optionalString isLinux ''export LD_LIBRARY_PATH="${cxxPath}"''}
      echo "Loading Sharp"
      ${nodejs}/bin/node -e "require('sharp')"
      echo "Loading Miniflare"
      ${nodejs}/bin/node -e "import('miniflare')"
      ${nodejs}/bin/node node_modules/workerd/bin/workerd --version
    )
    runHook postInstallCheck
  '';

  meta = {
    description = "Cloudflare API and Workers command-line interface";
    homepage = "https://developers.cloudflare.com/cf/";
    changelog = "https://github.com/cloudflare/cf/releases/tag/cf@${version}";
    license = with lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "cf";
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
