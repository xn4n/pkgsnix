#!/usr/bin/env bash
# Pin the upstream source archive and signed Linux binaries.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest dnscrypt-proxy DNSCrypt/dnscrypt-proxy '^[0-9]+\.[0-9]+\.[0-9]+$')"
skip_if_current dnscrypt-proxy "$version"

base="https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/$version"
source="https://codeload.github.com/DNSCrypt/dnscrypt-proxy/tar.gz/refs/tags/$version"
arm64="$base/dnscrypt-proxy-linux_arm64-$version.tar.gz"
x86_64="$base/dnscrypt-proxy-linux_x86_64-$version.tar.gz"
write_hashes "$version" \
  "aarch64-darwin-source=$source" \
  "aarch64-linux=$arm64" \
  "aarch64-linux-signature=$arm64.minisig" \
  "x86_64-linux=$x86_64" \
  "x86_64-linux-signature=$x86_64.minisig"
echo "dnscrypt-proxy: $current -> $version"
