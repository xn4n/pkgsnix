{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  assets = {
    "aarch64-darwin" = "cloudflared-darwin-arm64.tgz";
    "aarch64-linux" = "cloudflared-linux-arm64";
    "x86_64-linux" = "cloudflared-linux-amd64";
  };
  system = stdenvNoCC.hostPlatform.system;
  isDarwin = stdenvNoCC.hostPlatform.isDarwin;
  asset = assets.${system} or (throw "cloudflared has no packaged release for ${system}");
  license = fetchurl {
    url = "https://raw.githubusercontent.com/cloudflare/cloudflared/2026.12.0/LICENSE";
    hash = "sha256-WNHhf/5RCaeuKWyq/K39vmp9F28LxKsB4SpomwSZ2L0=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "cloudflared";
  inherit version;

  src = fetchurl {
    url = "https://github.com/cloudflare/cloudflared/releases/download/${version}/${asset}";
    hash = hashes.${system};
  };
  dontUnpack = !isDarwin;
  sourceRoot = if isDarwin then "." else null;
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 ${if isDarwin then "./cloudflared" else ''"$src"''} "$out/libexec/cloudflared"
    install -Dm755 ${./cloudflared-guard.sh} "$out/bin/cloudflared"
    substituteInPlace "$out/bin/cloudflared" --replace-fail '@REAL@' "$out/libexec/cloudflared"
    patchShebangs "$out/bin/cloudflared"
    install -Dm644 ${license} "$out/share/licenses/cloudflared/LICENSE"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    ${lib.optionalString isDarwin ''
      /usr/bin/codesign --verify --strict \
        -R='anchor apple generic and certificate leaf[subject.OU] = "68WVV388M8"' \
        "$out/libexec/cloudflared"
    ''}
    actual="$("$out/bin/cloudflared" version --short)"
    test "$actual" = "$version"
    "$out/bin/cloudflared" tunnel run --help > help
    grep -q -- '--token-file' help
    for args in "update" "--config /dev/null update" "service install" "tunnel --no-autoupdate=false run"; do
      # shellcheck disable=SC2086 # Interpret each fixed test case as arguments.
      if "$out/bin/cloudflared" $args > guard.log 2>&1; then
        exit 1
      fi
      grep -q 'managed through Nix' guard.log
    done
    runHook postInstallCheck
  '';

  meta = {
    description = "Cloudflare Tunnel connector and access client";
    homepage = "https://developers.cloudflare.com/tunnel/";
    changelog = "https://github.com/cloudflare/cloudflared/releases/tag/${version}";
    license = lib.licenses.asl20;
    mainProgram = "cloudflared";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames assets;
  };
}
