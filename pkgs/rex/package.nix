{
  lib,
  stdenvNoCC,
  fetchurl,
  fetchzip,
  unzip,
  stdenv,
  patchelf,
  glibc,
  pam,
  ncurses,
}:

let
  # Version, channel, commit and hashes live in hashes.json so update.sh can
  # rewrite them. Downloads are named after the commit they were built from.
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version channel commit;
  inherit (stdenv.hostPlatform) system isLinux;
  # Linux archives as tarballs, macOS only as a zip, as upstream's flake picks.
  archives = {
    aarch64-darwin = "darwin-arm64.zip";
    aarch64-linux = "linux-arm64.tar.gz";
    x86_64-linux = "linux-amd64.tar.gz";
  };

  # Upstream's Nix flake for this release (its immutable URL): it carries the
  # files the release archive lacks, the xterm-rex terminfo entry and the ssh
  # guard. Fetched at build time; the modules read the same pin.
  flake = fetchzip {
    inherit (sources.flake) url hash;
  };
in
stdenvNoCC.mkDerivation {
  pname = "rex";
  inherit version;

  # Upstream's release archive: the rex binary alone (the
  # CLI and the server), with no enclosing directory.
  src = fetchurl {
    url = "https://blob.superlogical.com/download/rex/${channel}/${commit}/rex-${archives.${system}}";
    hash = sources.hashes.${system};
  };

  nativeBuildInputs =
    lib.optional (lib.hasSuffix ".zip" archives.${system}) unzip ++ lib.optional isLinux patchelf;
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # Preserve the Apple Silicon signature and the Linux runpath for PAM,
  # which Rex loads at runtime.
  dontStrip = true;
  dontFixup = true;

  # The same files as upstream's flake installs: the binary, rex-open (rex
  # as `rex open`, for BROWSER=rex-open), the terminfo entry in both the Linux
  # and the macOS layout (a profile is read from both), and the ssh guard its
  # modules include in ssh_config.
  installPhase = ''
    runHook preInstall
    install -Dm755 rex "$out/bin/rex"
    ln -s rex "$out/bin/rex-open"
    for name in x/xterm-rex 78/xterm-rex r/rex 72/rex; do
      install -Dm644 ${flake}/xterm-rex.bin "$out/share/terminfo/$name"
    done
    install -Dm644 ${flake}/50-rex.conf "$out/share/rex/ssh_config.d/50-rex.conf"
  ''
  + lib.optionalString isLinux ''
    # Set the runpath before the interpreter to avoid patchelf#674.
    patchelf --set-rpath "${
      lib.makeLibraryPath [
        glibc
        pam
      ]
    }" "$out/bin/rex"
    patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$out/bin/rex"
  ''
  + ''
    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ ncurses ];
  installCheckPhase = ''
    runHook preInstallCheck
    HOME="$TMPDIR" "$out/bin/rex" version | tee version.txt
    grep -qF -- "$version" version.txt
    # The terminfo entry resolves under both names, and the ssh guard is
    # the block the modules expect.
    TERMINFO_DIRS="$out/share/terminfo" infocmp -1 xterm-rex >/dev/null
    TERMINFO_DIRS="$out/share/terminfo" infocmp -1 rex >/dev/null
    grep -q '^Match exec' "$out/share/rex/ssh_config.d/50-rex.conf"
    runHook postInstallCheck
  '';

  passthru = { inherit flake; };

  meta = {
    description = "Rex, Superlogical's multiplexer for all work (the rex CLI and server)";
    homepage = "https://www.superlogical.com/rex/docs";
    license = lib.licenses.unfree;
    mainProgram = "rex";
    platforms = builtins.attrNames archives;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
