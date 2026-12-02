#!/usr/bin/env bash
# Track the stable CLI release and check each archive against upstream's checksums.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

repo=atuinsh/atuin
version="$(gh_latest atuin "$repo" '^[0-9]+\.[0-9]+\.[0-9]+$')"
skip_if_current atuin "$version"

base="https://github.com/$repo/releases/download/v$version"
manifest="$(curl -fsSL "$base/sha256.sum")"
hashes='{}'
for target in aarch64-darwin=aarch64-apple-darwin \
  aarch64-linux=aarch64-unknown-linux-musl x86_64-linux=x86_64-unknown-linux-musl; do
  system=${target%%=*}
  asset="atuin-${target#*=}.tar.gz"
  want="$(awk -v asset="$asset" '$2 == asset || $2 == "*" asset {print $1}' <<<"$manifest")"
  [[ $want =~ ^[0-9a-fA-F]{64}$ ]] || { echo "atuin: no valid sha256 for $asset" >&2; exit 1; }
  hash="$(prefetch "$base/$asset" "$want")"
  hashes="$(jq --arg system "$system" --arg hash "$hash" '. + {($system): $hash}' <<<"$hashes")"
done
jq -n --arg v "$version" --argjson h "$hashes" '{version: $v, hashes: $h}' > hashes.json
echo "atuin: $current -> $version"
