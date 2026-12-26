{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  patchelf,
  llvmPackages,
}:

let
  # Version and hashes live in hashes.json so update.sh can rewrite them.
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version hashes;
  inherit (stdenv.hostPlatform) system isLinux;

  platform =
    {
      aarch64-darwin = "macos-arm64";
      x86_64-linux = "linux-x86_64";
      aarch64-linux = "linux-arm64";
    }
    .${system} or (throw "blood: unsupported system ${system}");

  # Upstream's source at the same tag, for std/ only (see installPhase).
  source = fetchurl {
    name = "blood-${version}-source.tar.gz";
    url = "https://github.com/anomalyco/blood/archive/refs/tags/v${version}.tar.gz";
    hash = hashes.src;
  };

  clang = "${llvmPackages.clang}/bin/clang";
  libllvm = "${lib.getLib llvmPackages.libllvm}/lib/libLLVM.so";

  wrapperArgs = [
    "--set-default"
    "BLOOD_TOOLCHAIN_AUTO"
    "0"
  ]
  ++ lib.optionals isLinux [
    # Blood takes the newest clang and libLLVM it finds on the system, and
    # Nix's loader can't open a distribution's libLLVM.
    "--set-default"
    "BLOOD_CC"
    clang
    "--set-default"
    "BLOOD_LIBLLVM"
    libllvm
  ];

  # The command is the first argument that is neither a flag nor the value of
  # one (toolchain_first_verb in compiler/drive_core/toolchain/dispatch.blood).
  guard = ''
    skip=
    for arg in "$@"; do
      if [ -n "$skip" ]; then skip=; continue; fi
      case $arg in
        --) break ;;
        --db|--slot|--store-branch|--self-profile-trace|--color|--format) skip=1 ;;
        -*) ;;
        update)
          echo "blood: installed through Nix; update the flake input that provides it instead" >&2
          exit 1
          ;;
        *) break ;;
      esac
    done
  '';
in
stdenv.mkDerivation {
  pname = "blood";
  inherit version;

  # The compiler itself goes in an output that profiles don't link, so only
  # the wrappers, which refuse `blood update`, are installed as commands.
  outputs = [
    "out"
    "toolchain"
  ];
  # Or clang puts $out/lib in the rpath of the std-store's runtime, and the two
  # outputs refer to each other.
  env.NIX_NO_SELF_RPATH = true;

  # Upstream's prebuilt release, the archive tools/install/install.sh installs.
  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-${platform}.tar.gz";
    hash = hashes.${system};
  };

  sourceRoot = ".";

  nativeBuildInputs = [ makeWrapper ] ++ lib.optional isLinux patchelf;

  dontConfigure = true;
  dontBuild = true;
  # The std-store is sealed against the exact bytes of the compiler.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    export HOME="$TMPDIR"
    # The layout install.sh makes under ~/.blood/toolchains: blood finds
    # std-store/ and share/ beside its own binary.
    root="$toolchain/libexec/blood"
    mkdir -p "$root" "$out/share"
    install -m755 blood blood-dev "$root/"
    cp -r share "$root/"
    ln -s "$root/share" "$out/share/blood"
  ''
  + (
    if isLinux then
      ''
        # Linked against glibc only; point them at Nix's loader.
        patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$root/blood"
        patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$root/blood-dev"
        # That changes the compiler's bytes, and with them its identity, so it
        # refuses the std-store upstream sealed. Seal one for it from the same
        # release's std/, with the command upstream's release build uses.
        mkdir source
        tar -xzf ${source} -C source --strip-components=1 blood-${version}/std
        echo 'Workspace { members: ["std"] }' > source/workspace.blood
        (
          cd source
          BLOOD_CC=${clang} BLOOD_LIBLLVM=${libllvm} \
            "$root/blood" build --std-store "$root/std-store"
        )
      ''
    else
      ''
        cp -r std-store "$root/"
      ''
  )
  + ''
    # Updates come through this flake: no `blood update`, which would install
    # a second copy into ~/.blood, and no download of the version a project
    # pins unless the user sets BLOOD_TOOLCHAIN_AUTO.
    makeWrapper "$root/blood" "$out/bin/blood" \
      ${lib.escapeShellArgs wrapperArgs} --run ${lib.escapeShellArg guard}
    makeWrapper "$root/blood-dev" "$out/bin/blood-dev" ${lib.escapeShellArgs wrapperArgs}
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR/home"
    mkdir "$HOME"
    test ! -e "$out/libexec"
    "$out/bin/blood" --version | grep -q "^blood $version "
    "$out/bin/blood-dev" --help >/dev/null
    # --help, so that a command the guard misses changes nothing.
    for args in "update" "--no-color update" "--color never update"; do
      # shellcheck disable=SC2086 # one command per word list
      if "$out/bin/blood" $args --help > guard.log 2>&1; then
        echo "blood $args was not refused" >&2
        exit 1
      fi
      grep -q 'installed through Nix' guard.log
    done
    # Fails unless the compiler accepts its std-store.
    (cd "$HOME" && "$out/bin/blood" new hello && cd hello && "$out/bin/blood" check)
  ''
  + lib.optionalString isLinux ''
    # Building needs clang; on macOS that is Apple's, outside the sandbox.
    (cd "$HOME/hello" && "$out/bin/blood" test && test "$("$out/bin/blood" run)" = "hello from hello")
  ''
  + ''
    runHook postInstallCheck
  '';

  meta = {
    description = "Blood, a memory-safe systems language with typed effects and built-in verification (upstream's prebuilt release)";
    homepage = "https://blood-lang.org";
    changelog = "https://github.com/anomalyco/blood/releases/tag/v${version}";
    license = lib.licenses.mit;
    mainProgram = "blood";
    platforms = [
      "aarch64-darwin"
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
