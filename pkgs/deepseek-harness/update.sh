#!/usr/bin/env bash
# Follow the official npm latest channel, including release candidates, with
# the security overrides of security-overrides.json on top.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

registry=https://registry.npmjs.org
release="$(curl -fsSL "$registry/@deepseek-ai%2fdsh/latest")"
version="$(jq -er .version <<<"$release")"
check_version deepseek-harness "$version" '^[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta|rc)\.[0-9]+)?$'
skip_if_current deepseek-harness "$version"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Resolved first without the overrides, from the current lock so unchanged
# resolutions stay as they are.
cp install-lock/package-lock.json "$tmp/"
jq --arg v "$version" '.dependencies["@deepseek-ai/dsh"] = $v | del(.overrides)' \
  install-lock/package.json > "$tmp/package.json"
nix shell --inputs-from ../.. nixpkgs#nodejs_24 --command npm install --prefix "$tmp" --cache "$tmp/cache" \
  --registry "$registry" --package-lock-only --ignore-scripts --no-audit --no-fund
npm_security_overrides "$tmp" security-overrides.json

integrity="$(jq -er .dist.integrity <<<"$release")"
jq -e --arg v "$version" --arg integrity "$integrity" '
  .packages["node_modules/@deepseek-ai/dsh"] | .version == $v and .integrity == $integrity
' "$tmp/package-lock.json" >/dev/null
jq -e '
  .packages | del(.[""]) | all(.[]; (.resolved | startswith("https://registry.npmjs.org/")) and (.integrity | startswith("sha512-")))
' "$tmp/package-lock.json" >/dev/null

cp "$tmp/"package*.json install-lock/
jq -n --arg v "$version" '{version: $v}' > hashes.json
echo "deepseek-harness: $current -> $version"
