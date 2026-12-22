{
  lib,
  stdenvNoCC,
  stdenv,
  fetchurl,
  patchelf,
}:

let
  versionData = lib.importJSON ./hashes.json;
  system = stdenv.hostPlatform.system;
  baseUrl = "https://dl.earendil.com/pi-roam/stable/files";
  target =
    {
      aarch64-darwin = "darwin-arm64";
      aarch64-linux = "linux-arm64";
      x86_64-linux = "linux-x64";
    }
    .${system} or (throw "pi-roam: unsupported system ${system}");

  roamSrc = fetchurl {
    url = "${baseUrl}/${versionData.roam.file}";
    hash = versionData.roam.hash;
  };
  nodeData = versionData.node.${system} or (throw "pi-roam: unsupported system ${system}");
  nodeSrc = fetchurl {
    url = "${baseUrl}/${nodeData.file}";
    hash = nodeData.hash;
  };
  piEnvData = versionData.piEnv.${system} or (throw "pi-roam: unsupported system ${system}");
  piEnvSrc = fetchurl {
    url = "${baseUrl}/${piEnvData.file}";
    hash = piEnvData.hash;
  };
in
stdenvNoCC.mkDerivation {
  pname = "pi-roam";
  inherit (versionData) version;
  dontUnpack = true;

  # Node's ELF keeps its text 2 MiB-aligned (it remaps it to huge pages).
  # patchelf 0.19 breaks that when it sets the interpreter before the rpath,
  # which autoPatchelfHook does, and the binary segfaults on start; the other
  # order works with old and new patchelf alike. Patch node by hand: rpath,
  # then interpreter.
  nativeBuildInputs = lib.optional stdenv.hostPlatform.isLinux patchelf;
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    root="$out/lib/pi-roam"
    mkdir -p "$root/node" "$root/pi-env" "$out/bin"

    tar -xzf ${roamSrc} -C "$root"
    tar -xzf ${nodeSrc} -C "$root/node"
    tar -xzf ${piEnvSrc} -C "$root/pi-env"

    chmod +x "$root/bin/pi-roam" "$root/node/bin/node" "$root/node/bin/esbuild" \
      "$root/pi-env/pi-env-${target}/pi-env"
  ''
  + lib.optionalString stdenv.hostPlatform.isLinux ''
    rpath="$root/node/lib:${
      lib.makeLibraryPath [
        stdenv.cc.cc.lib
        stdenv.cc.cc.libgcc
      ]
    }"
    patchelf --set-rpath "$rpath" "$root/node/bin/node"
    patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$root/node/bin/node"
    patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$root/node/bin/esbuild"
    patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} \
      "$root/pi-env/pi-env-${target}/pi-env"
  ''
  + ''
    ln -s "$root/bin/pi-roam" "$out/bin/pi-roam"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    test "$("$out/lib/pi-roam/node/bin/node" --version)" = "v${versionData.nodeVersion}"
    "$out/lib/pi-roam/node/bin/esbuild" --version >/dev/null
    "$out/lib/pi-roam/pi-env/pi-env-${target}/pi-env" --version >/dev/null
    "$out/bin/pi-roam" --help >/dev/null
    runHook postInstallCheck
  '';

  meta = {
    description = "Pi Roam server and CLI, assembled from upstream release archives with bundled Node.js 26 and pi-env";
    homepage = "https://pi.dev/download";
    license = lib.licenses.mit;
    mainProgram = "pi-roam";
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
