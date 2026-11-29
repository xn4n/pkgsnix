#!/usr/bin/env bash
# Follow Google's installer manifests and verify each tarball's SHA-512.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

base=https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests
darwin="$(curl -fsSL "$base/darwin_arm64.json")"
arm="$(curl -fsSL "$base/linux_arm64.json")"
x64="$(curl -fsSL "$base/linux_amd64.json")"
version="$(jq -er .version <<<"$darwin")"
check_version antigravity-cli "$version" '^[0-9]+\.[0-9]+\.[0-9]+$'
if ! jq -e --arg v "$version" '.version == $v' <<<"$arm" >/dev/null ||
  ! jq -e --arg v "$version" '.version == $v' <<<"$x64" >/dev/null; then
  echo "antigravity-cli: waiting for the same version on all platforms"
  exit 0
fi
skip_if_current antigravity-cli "$version"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
source_for() {
  local manifest=$1 platform=$2 archive=$3 url sha512 hash
  url="$(jq -er .url <<<"$manifest")"
  sha512="$(jq -er .sha512 <<<"$manifest")"
  local prefix="https://storage.googleapis.com/antigravity-public/antigravity-cli/$version-"
  local build="${url#"$prefix"}"
  build="${build%/"$platform"/"$archive"}"
  if [[ ! $build =~ ^[0-9]+$ || $url != "$prefix$build/$platform/$archive" || ! $sha512 =~ ^[0-9a-f]{128}$ ]]; then
    echo "antigravity-cli: unexpected release metadata for $platform" >&2
    return 1
  fi
  curl -fsSL "$url" -o "$tmp/$archive"
  printf '%s  %s\n' "$sha512" "$tmp/$archive" | sha512sum --check --status
  hash="$(python3 -c 'import base64, sys; print("sha512-" + base64.b64encode(bytes.fromhex(sys.argv[1])).decode())' "$sha512")"
  jq -n --arg url "$url" --arg hash "$hash" '{ $url, $hash }'
}

darwin_source="$(source_for "$darwin" darwin-arm cli_mac_arm64.tar.gz)"
arm_source="$(source_for "$arm" linux-arm cli_linux_arm64.tar.gz)"
x64_source="$(source_for "$x64" linux-x64 cli_linux_x64.tar.gz)"
jq -n --arg v "$version" --argjson d "$darwin_source" --argjson a "$arm_source" --argjson x "$x64_source" \
  '{version: $v, sources: {"aarch64-darwin": $d, "aarch64-linux": $a, "x86_64-linux": $x}}' > hashes.json
echo "antigravity-cli: $current -> $version"
