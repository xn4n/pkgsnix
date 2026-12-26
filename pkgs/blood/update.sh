#!/usr/bin/env bash
# Bump hashes.json to the latest Blood release on GitHub. Each archive must
# match the release's SHA256SUMS.txt and GitHub's digest; the tag's source
# (std/, which Linux seals again) has neither and is pinned by its hash.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest blood anomalyco/blood '^[0-9]+\.[0-9]+\.[0-9]+$')"
skip_if_current blood "$version"

repo="https://github.com/anomalyco/blood"
base="$repo/releases/download/v$version"
src="$(prefetch "$repo/archive/refs/tags/v$version.tar.gz")"
# Read by write_hashes.
# shellcheck disable=SC2034
sums="$base/SHA256SUMS.txt"
write_hashes "$version" \
  aarch64-darwin="$base/blood-$version-macos-arm64.tar.gz" \
  aarch64-linux="$base/blood-$version-linux-arm64.tar.gz" \
  x86_64-linux="$base/blood-$version-linux-x86_64.tar.gz"
jq --arg s "$src" '.hashes.src = $s | .hashes |= (to_entries | sort_by(.key) | from_entries)' \
  hashes.json > hashes.json.new
mv hashes.json.new hashes.json
echo "blood: $current -> $version"
