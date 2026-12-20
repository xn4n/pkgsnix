{
  lib,
  stdenvNoCC,
  fetchurl,
  minisign,
  unzip,
}:

let
  linux = lib.importJSON ./hashes.json;
  # macOS has its own pin: upstream's macOS ZIP for 2.1.22 holds a 2.1.21
  # executable, so macOS stays on the last release whose ZIP carries its own
  # version. update.sh leaves this file alone; see the README.
  darwin = lib.importJSON ./darwin.json;

  system = stdenvNoCC.hostPlatform.system;
  isDarwin = stdenvNoCC.hostPlatform.isDarwin;
  version = if isDarwin then darwin.version else linux.version;
  assets = {
    "aarch64-darwin" = "macos_arm64-${version}.zip";
    "aarch64-linux" = "linux_arm64-${version}.tar.gz";
    "x86_64-linux" = "linux_x86_64-${version}.tar.gz";
  };
  asset = assets.${system} or (throw "dnscrypt-proxy has no packaged release for ${system}");
  url = "https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/${version}/dnscrypt-proxy-${asset}";
  hashes =
    if isDarwin then
      {
        archive = darwin.hash;
        signature = darwin.signature;
      }
    else
      {
        archive = linux.hashes.${system};
        signature = linux.hashes."${system}-signature";
      };
in
stdenvNoCC.mkDerivation {
  pname = "dnscrypt-proxy";
  inherit version;

  src = fetchurl {
    inherit url;
    hash = hashes.archive;
  };

  nativeBuildInputs = [ minisign ] ++ lib.optional isDarwin unzip;

  # Verify the archive before unpacking with the release key from the
  # upstream installation guide, not the separate resolver-list key.
  preUnpack = ''
    minisign -Vm "$src" -x "${
      fetchurl {
        url = "${url}.minisig";
        hash = hashes.signature;
      }
    }" -P RWTk1xXqcTODeYttYMCMLo0YJHaFEHn7a3akqHlb/7QvIQXHVPxKbjB5
  '';

  # The macOS ZIP puts its files at the archive root; Linux uses a directory.
  sourceRoot = if isDarwin then "." else null;

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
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
    platforms = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];
  };
}
