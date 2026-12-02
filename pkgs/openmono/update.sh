#!/usr/bin/env bash
# Track the standard and Nerd OpenMono desktop font releases.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest openmono anomalyco/openmono '^[0-9]+\.[0-9]+$')"
skip_if_current openmono "$version"

release_url="https://github.com/anomalyco/openmono/releases/download/v$version"
write_hashes "$version" \
  "OpenMono=$release_url/OpenMono-$version.zip" \
  "OpenMonoNerd=$release_url/OpenMonoNerd-$version.zip"
echo "openmono: $current -> $version"
