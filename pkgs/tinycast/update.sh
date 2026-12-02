#!/usr/bin/env bash
# Track upstream's stable Apple Silicon zip and verify GitHub's asset digest.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

repo=abue-ammar/tinycast
version="$(gh_latest tinycast "$repo" '^[0-9]+\.[0-9]+\.[0-9]+$')"
skip_if_current tinycast "$version"

write_hashes "$version" \
  "Tinycast.zip=https://github.com/$repo/releases/download/v$version/Tinycast-$version.zip"
echo "tinycast: $current -> $version"
