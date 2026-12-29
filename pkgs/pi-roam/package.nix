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
  # Every system's, as upstream's installer does: the server puts the one of
  # an SSH host's system on that host.
  piEnvSrcs = lib.mapAttrsToList (
    _: piece:
    fetchurl {
      url = "${baseUrl}/${piece.file}";
      inherit (piece) hash;
    }
  ) versionData.piEnv;
in
stdenvNoCC.mkDerivation {
  pname = "pi-roam";
  inherit (versionData) version;
  dontUnpack = true;

  # Node's ELF keeps its text 2 MiB-aligned (it remaps it to huge pages).
  # patchelf 0.19 breaks that when it sets the interpreter before the rpath,
  # which autoPatchelfHook does, and the binary segfaults on start; the other
  # order works with old and new patchelf alike. Patch node by hand: rpath,
  # then interpreter. esbuild and pi-env are statically linked and need no
  # patching.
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
    for src in ${toString piEnvSrcs}; do
      tar -xzf "$src" -C "$root/pi-env"
    done

    chmod +x "$root/bin/pi-roam" "$root/node/bin/node" "$root/node/bin/esbuild" \
      "$root/pi-env/pi-env-${target}/pi-env"

    # The Radius plugin's `pi-env install` sets up a user service of its own
    # that runs a copy in the home directory. With this variable, which the
    # Home Manager module sets, it leaves the service to Nix.
    substituteInPlace "$root/node_modules/@earendil-works/pi-roam/plugins/radius/agent-cli.ts" \
      --replace-fail 'spawn(daemon, args, {' \
        'spawn(daemon, args[0] === "install" && process.env.PI_ROAM_AGENT_NO_SERVICE === "1" ? [...args, "--no-service"] : args, {'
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
    for system in ${toString (builtins.attrNames versionData.piEnv)}; do
      test -e "$out/lib/pi-roam/pi-env/pi-env-$system/pi-env" ||
        test -e "$out/lib/pi-roam/pi-env/pi-env-$system/pi-env.exe"
    done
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
