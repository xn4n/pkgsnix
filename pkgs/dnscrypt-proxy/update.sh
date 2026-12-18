#!/usr/bin/env bash
# Bump hashes.json from the official archives and detached signatures.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest dnscrypt-proxy DNSCrypt/dnscrypt-proxy '^[0-9]+\.[0-9]+\.[0-9]+$')"
skip_if_current dnscrypt-proxy "$version"

base="https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/$version"
macos="$base/dnscrypt-proxy-macos_arm64-$version.tar.gz"
arm64="$base/dnscrypt-proxy-linux_arm64-$version.tar.gz"
x86_64="$base/dnscrypt-proxy-linux_x86_64-$version.tar.gz"
write_hashes "$version" \
  "aarch64-darwin=$macos" \
  "aarch64-darwin-signature=$macos.minisig" \
  "aarch64-linux=$arm64" \
  "aarch64-linux-signature=$arm64.minisig" \
  "x86_64-linux=$x86_64" \
  "x86_64-linux-signature=$x86_64.minisig"
echo "dnscrypt-proxy: $current -> $version"
