#!/usr/bin/env bash
# Bump the upstream binary release using its checksums and GitHub digests.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest leaf RivoLink/leaf '^[0-9]+\.[0-9]+\.[0-9]+$')"
skip_if_current leaf "$version"

base="https://github.com/RivoLink/leaf/releases/download/$version"
sums="$base/checksums.txt"
write_hashes "$version" \
  aarch64-darwin="$base/leaf-macos-arm64" \
  aarch64-linux="$base/leaf-linux-arm64" \
  x86_64-linux="$base/leaf-linux-x86_64"
echo "leaf: $current -> $version"
