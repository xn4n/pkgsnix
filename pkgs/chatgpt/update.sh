#!/usr/bin/env bash
# Follow OpenAI's stable Apple Silicon Sparkle appcast.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

release="$(curl -fsSL https://persistent.oaistatic.com/codex-app-prod/appcast.xml | python3 ../../scripts/macos-app-release.py chatgpt)"
version="$(jq -er .version <<<"$release")"
url="$(jq -er .url <<<"$release")"
check_version chatgpt "$version" '^[0-9]{2}\.[0-9]{3,4}\.[0-9]{1,8}$'
skip_if_current chatgpt "$version"
hash="$(prefetch "$url")"
jq -n --arg v "$version" --arg u "$url" --arg h "$hash" \
  '{version: $v, url: $u, hashes: {"ChatGPT.zip": $h}}' > hashes.json
echo "chatgpt: $current -> $version"
