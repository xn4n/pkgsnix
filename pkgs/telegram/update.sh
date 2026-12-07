#!/usr/bin/env bash
# Follow stable Telegram Desktop releases and verify GitHub's asset digest.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

repo=telegramdesktop/tdesktop
version="$(gh_latest telegram "$repo")"
skip_if_current telegram "$version"
url="https://github.com/$repo/releases/download/v$version/td-setup-mac-$version.dmg"
hash="$(prefetch "$url")"
jq -n --arg v "$version" --arg h "$hash" \
  '{version: $v, hashes: {"aarch64-darwin": $h}}' > hashes.json
echo "telegram: $current -> $version"
