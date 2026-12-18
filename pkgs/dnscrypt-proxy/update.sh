#!/usr/bin/env bash
# Bump hashes.json from the official archives and detached signatures.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest dnscrypt-proxy DNSCrypt/dnscrypt-proxy '^[0-9]+\.[0-9]+\.[0-9]+$')"
skip_if_current dnscrypt-proxy "$version"

base="https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/$version"
# Upstream has published both ZIP and tar.gz for macOS. Select a format only
# if the release lists the archive and its detached signature together.
assets="$(gh release view "$version" -R DNSCrypt/dnscrypt-proxy --json assets)"
macos_archive="$(jq -er --arg stem "dnscrypt-proxy-macos_arm64-$version" '
  [.assets[].name] as $names |
  first(("zip", "tar.gz") as $ext |
    select(($names | index($stem + "." + $ext)) != null and
           ($names | index($stem + "." + $ext + ".minisig")) != null) |
    $ext)
' <<<"$assets")"
macos="$base/dnscrypt-proxy-macos_arm64-$version.$macos_archive"
arm64="$base/dnscrypt-proxy-linux_arm64-$version.tar.gz"
x86_64="$base/dnscrypt-proxy-linux_x86_64-$version.tar.gz"
write_hashes "$version" \
  "aarch64-darwin=$macos" \
  "aarch64-darwin-signature=$macos.minisig" \
  "aarch64-linux=$arm64" \
  "aarch64-linux-signature=$arm64.minisig" \
  "x86_64-linux=$x86_64" \
  "x86_64-linux-signature=$x86_64.minisig"
jq --arg format "$macos_archive" '. + {macosArchive: $format}' hashes.json > hashes.json.tmp
mv hashes.json.tmp hashes.json
echo "dnscrypt-proxy: $current -> $version"
