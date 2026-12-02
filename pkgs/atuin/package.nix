{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  bash,
  checkUpdates ? false,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  inherit (stdenvNoCC.hostPlatform) system;
  platforms = {
    aarch64-darwin = "aarch64-apple-darwin";
    aarch64-linux = "aarch64-unknown-linux-musl";
    x86_64-linux = "x86_64-unknown-linux-musl";
  };
in
stdenvNoCC.mkDerivation {
  pname = "atuin";
  inherit version;

  src = fetchurl {
    url = "https://github.com/atuinsh/atuin/releases/download/v${version}/atuin-${platforms.${system}}.tar.gz";
    hash = hashes.${system};
  };

  nativeBuildInputs = [ makeWrapper ];
  nativeInstallCheckInputs = [ bash ];
  dontConfigure = true;
  dontBuild = true;
  # Linux uses the static musl release. Keep the macOS code signature intact.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 atuin "$out/bin/atuin"
    install -Dm644 LICENSE "$out/share/licenses/atuin/LICENSE"
  ''
  + lib.optionalString (!checkUpdates) ''
    wrapProgram "$out/bin/atuin" --set ATUIN_UPDATE_CHECK false
  ''
  + ''
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR"
    "$out/bin/atuin" --version > version.txt
    grep -qE "^atuin ${lib.escapeRegex version}([[:space:]]|$)" version.txt
    "$out/bin/atuin" init bash > init.bash
    test -s init.bash
    bash -n init.bash
    runHook postInstallCheck
  '';

  meta = {
    description = "Searchable shell history and session tracking";
    homepage = "https://atuin.sh/";
    changelog = "https://github.com/atuinsh/atuin/releases/tag/v${version}";
    license = lib.licenses.mit;
    mainProgram = "atuin";
    platforms = builtins.attrNames platforms;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
