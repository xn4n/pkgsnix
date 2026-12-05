#!/usr/bin/env bash
# Pin the stable Apple Silicon app, including rebuilds of the same version.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../../scripts/update-lib.sh
. ../../../scripts/update-lib.sh

release="$(curl -fsSL --proto '=https' 'https://dl.superlogical.com/public/rex-app/stable-arm64/appcast.xml' |
  python3 ../../../scripts/macos-app-release.py rex-app)"
version="$(jq -er .version <<<"$release")"
build="$(jq -er .build <<<"$release")"
url="$(jq -er .url <<<"$release")"
check_version rex-app "$version"
check_version rex-app "$build" '^[0-9]{1,16}$'
current="$(jq -r '.version // "none"' hashes.json 2>/dev/null || echo none)"
current_build="$(jq -r '.build // "none"' hashes.json 2>/dev/null || echo none)"
if [ "$version" = "$current" ] && [ "$build" = "$current_build" ]; then
  echo "rex-app: $version ($build) is latest"
  exit 0
fi
hash="$(prefetch "$url")"
jq -n --arg v "$version" --arg b "$build" --arg u "$url" --arg h "$hash" \
  '{version: $v, build: $b, url: $u, hashes: {"aarch64-darwin": $h}}' > hashes.json
echo "rex-app: $current ($current_build) -> $version ($build)"
