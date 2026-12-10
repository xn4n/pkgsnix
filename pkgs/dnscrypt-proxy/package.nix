{
  lib,
  stdenvNoCC,
  fetchurl,
  minisign,
  unzip,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  assets = {
    "aarch64-darwin" = "macos_arm64-${version}.zip";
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

  nativeBuildInputs = [ minisign ] ++ lib.optional stdenvNoCC.hostPlatform.isDarwin unzip;

  # Verify the archive before unpacking with the release key from the
  # upstream installation guide, not the separate resolver-list key.
  preUnpack = ''
    minisign -Vm "$src" -x "${signature}" \
      -P RWTk1xXqcTODeYttYMCMLo0YJHaFEHn7a3akqHlb/7QvIQXHVPxKbjB5
  '';

  # The macOS ZIP puts its files at the archive root; Linux uses a directory.
  sourceRoot = if stdenvNoCC.hostPlatform.isDarwin then "." else null;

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
    actual="$("$out/bin/dnscrypt-proxy" -version)"
    test "$actual" = "$version"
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
