#!/usr/bin/env bash
# Track the standard and Nerd OpenMono desktop font releases.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

tag="$(curl -fsSL https://api.github.com/repos/anomalyco/openmono/releases/latest | jq -er .tag_name)"
version="${tag#v}"
check_version openmono "$version" '^[0-9]+\.[0-9]+$'
skip_if_current openmono "$version"

release_url="https://github.com/anomalyco/openmono/releases/download/v$version"
standard="$(prefetch "$release_url/OpenMono-$version.zip")"
nerd="$(prefetch "$release_url/OpenMonoNerd-$version.zip")"
jq -n --arg v "$version" --arg standard "$standard" --arg nerd "$nerd" \
  '{version: $v, hashes: {OpenMono: $standard, OpenMonoNerd: $nerd}}' > hashes.json
echo "openmono: $current -> $version"
