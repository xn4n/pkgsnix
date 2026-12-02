#!/usr/bin/env bash
# Track the OpenMono Nerd desktop font release.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../../scripts/update-lib.sh
. ../../../scripts/update-lib.sh

tag="$(curl -fsSL https://api.github.com/repos/anomalyco/openmono/releases/latest | jq -er .tag_name)"
version="${tag#v}"
check_version openmono-nerd "$version" '^[0-9]+\.[0-9]+$'
skip_if_current openmono-nerd "$version"

hash="$(prefetch "https://github.com/anomalyco/openmono/releases/download/v$version/OpenMonoNerd-$version.zip")"
jq -n --arg v "$version" --arg h "$hash" '{version: $v, hash: $h}' > hashes.json
echo "openmono-nerd: $current -> $version"
