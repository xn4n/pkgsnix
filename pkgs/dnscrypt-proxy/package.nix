{
  lib,
  stdenvNoCC,
  fetchurl,
  minisign,
  buildGo127Module,
}:

let
  inherit (lib.importJSON ./hashes.json) version hashes;
  system = stdenvNoCC.hostPlatform.system;
  linuxAsset = {
    "aarch64-linux" = "linux_arm64";
    "x86_64-linux" = "linux_x86_64";
  };
  url = "https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/${version}/dnscrypt-proxy-${linuxAsset.${system}}-${version}.tar.gz";

  installExamples = dir: ''
    install -Dm644 -t "$out/share/dnscrypt-proxy" "${dir}"/example-dnscrypt-proxy.toml "${dir}"/example-*.txt "${dir}"/localhost.pem
    install -Dm644 LICENSE "$out/share/licenses/dnscrypt-proxy/LICENSE"
  '';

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
    platforms = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];
  };

  # Upstream's replacement macOS ZIP for 2.1.22 contains a 2.1.21
  # executable. Build the tagged source with its vendored dependencies.
  darwin = buildGo127Module {
    pname = "dnscrypt-proxy";
    inherit version meta installCheckPhase;
    src = fetchurl {
      url = "https://codeload.github.com/DNSCrypt/dnscrypt-proxy/tar.gz/refs/tags/${version}";
      name = "dnscrypt-proxy-${version}.tar.gz";
      hash = hashes."aarch64-darwin-source";
    };
    vendorHash = null;
    subPackages = [ "dnscrypt-proxy" ];
    postInstall = installExamples "dnscrypt-proxy";
    doInstallCheck = true;
  };

  linux = stdenvNoCC.mkDerivation {
    pname = "dnscrypt-proxy";
    inherit version installCheckPhase;
    src = fetchurl {
      inherit url;
      hash = hashes.${system};
    };
    nativeBuildInputs = [ minisign ];
    preUnpack = ''
      minisign -Vm "$src" -x "${
        fetchurl {
          url = "${url}.minisig";
          hash = hashes."${system}-signature";
        }
      }" -P RWTk1xXqcTODeYttYMCMLo0YJHaFEHn7a3akqHlb/7QvIQXHVPxKbjB5
    '';
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true;
    installPhase = ''
      runHook preInstall
      install -Dm755 dnscrypt-proxy "$out/bin/dnscrypt-proxy"
      ${installExamples "."}
      runHook postInstall
    '';
    doInstallCheck = true;
    meta = meta // {
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    };
  };
in
if stdenvNoCC.hostPlatform.isDarwin then darwin else linux
