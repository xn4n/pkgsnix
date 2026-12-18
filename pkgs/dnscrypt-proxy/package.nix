{
  lib,
  stdenvNoCC,
  fetchurl,
  minisign,
  unzip,
}:

let
  release = lib.importJSON ./hashes.json;
  inherit (release) version hashes;
  macosArchive = release.macosArchive or "zip";
  macosZip = stdenvNoCC.hostPlatform.isDarwin && macosArchive == "zip";
  assets = {
    "aarch64-darwin" = "macos_arm64-${version}.${macosArchive}";
    "aarch64-linux" = "linux_arm64-${version}.tar.gz";
    "x86_64-linux" = "linux_x86_64-${version}.tar.gz";
  };
  system = stdenvNoCC.hostPlatform.system;
  asset = assets.${system} or (throw "dnscrypt-proxy has no packaged release for ${system}");
  url = "https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/${version}/dnscrypt-proxy-${asset}";
  signature = fetchurl {
    url = "${url}.minisig";
    hash = hashes."${system}-signature";
  };
in
stdenvNoCC.mkDerivation {
  pname = "dnscrypt-proxy";
  inherit version;

  src = fetchurl {
    inherit url;
    hash = hashes.${system};
  };

  nativeBuildInputs = [ minisign ] ++ lib.optional macosZip unzip;
  sourceRoot = if macosZip then "." else null;

  # Verify the archive before unpacking with the release key from the
  # upstream installation guide, not the separate resolver-list key.
  preUnpack = ''
    minisign -Vm "$src" -x "${signature}" \
      -P RWTk1xXqcTODeYttYMCMLo0YJHaFEHn7a3akqHlb/7QvIQXHVPxKbjB5
  '';

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    # The ZIP normally unpacks at the root; also accept a macos-arm64 folder.
    if [ ! -f dnscrypt-proxy ] && [ -f macos-arm64/dnscrypt-proxy ]; then
      cd macos-arm64
    fi
    install -Dm755 dnscrypt-proxy "$out/bin/dnscrypt-proxy"
    install -Dm644 -t "$out/share/dnscrypt-proxy" example-dnscrypt-proxy.toml example-*.txt localhost.pem
    install -Dm644 LICENSE "$out/share/licenses/dnscrypt-proxy/LICENSE"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    if actual="$("$out/bin/dnscrypt-proxy" -version 2>&1)"; then
      if [ "$actual" != "$version" ]; then
        printf 'dnscrypt-proxy: expected version %s, got %s\n' "$version" "$actual" >&2
        exit 1
      fi
    else
      status=$?
      printf 'dnscrypt-proxy -version exited %s: %s\n' "$status" "$actual" >&2
      exit "$status"
    fi
    runHook postInstallCheck
  '';

  meta = {
    description = "DNS proxy supporting encrypted DNS protocols";
    homepage = "https://github.com/DNSCrypt/dnscrypt-proxy";
    changelog = "https://github.com/DNSCrypt/dnscrypt-proxy/releases/tag/${version}";
    license = lib.licenses.isc;
    mainProgram = "dnscrypt-proxy";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames assets;
  };
}
