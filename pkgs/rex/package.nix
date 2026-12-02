{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  stdenv,
  patchelf,
  glibc,
  pam,
}:

let
  # Version, channel, commit and hash live in hashes.json so update.sh can
  # rewrite them. Downloads are named after the commit they were built from.
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version channel commit;
  inherit (stdenv.hostPlatform) system isLinux;
  platforms = {
    aarch64-darwin = "darwin-arm64";
    aarch64-linux = "linux-arm64";
    x86_64-linux = "linux-amd64";
  };
  platform = platforms.${system};
in
stdenvNoCC.mkDerivation {
  pname = "rex";
  inherit version;

  # Upstream's release archive: the rex binary alone (the
  # CLI and the server), with no enclosing directory.
  src = fetchurl {
    url = "https://blob.superlogical.com/download/rex/${channel}/${commit}/rex-${platform}.zip";
    hash = sources.hashes.${system};
  };

  nativeBuildInputs = [ unzip ] ++ lib.optional isLinux patchelf;
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # Preserve the Apple Silicon signature and the Linux runpath for PAM,
  # which Rex loads at runtime.
  dontStrip = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 rex "$out/bin/rex"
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
  installCheckPhase = ''
    runHook preInstallCheck
    HOME="$TMPDIR" "$out/bin/rex" version | tee version.txt
    grep -qF -- "$version" version.txt
    runHook postInstallCheck
  '';

  meta = {
    description = "Rex, Superlogical's multiplexer for all work (the rex CLI and server)";
    homepage = "https://www.superlogical.com/rex/docs";
    license = lib.licenses.unfree;
    mainProgram = "rex";
    platforms = builtins.attrNames platforms;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
