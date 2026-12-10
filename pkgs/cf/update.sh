#!/usr/bin/env bash
# Resolve the published npm release and pin its full runtime dependency graph.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

registry=https://registry.npmjs.org
release="$(curl -fsSL "$registry/cf/latest")"
version="$(jq -er .version <<<"$release")"
check_version cf "$version" '^[0-9]+\.[0-9]+\.[0-9]+$'
skip_if_current cf "$version"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cp install-lock/package-lock.json "$tmp/"
jq --arg v "$version" '.dependencies.cf = $v' install-lock/package.json > "$tmp/package.json"
nix shell ../..#nodejs-24-lts --command npm install --prefix "$tmp" --cache "$tmp/cache" \
  --registry "$registry" --package-lock-only --ignore-scripts --no-audit --no-fund

integrity="$(jq -er .dist.integrity <<<"$release")"
jq -e --arg v "$version" --arg integrity "$integrity" '
  .packages["node_modules/cf"] | .version == $v and .integrity == $integrity
' "$tmp/package-lock.json" >/dev/null
jq -e '
  .packages | del(.[""]) |
  all(.[]; (.resolved | startswith("https://registry.npmjs.org/"))
    and (.integrity | startswith("sha512-")))
' "$tmp/package-lock.json" >/dev/null

cp "$tmp/"package*.json install-lock/
jq -n --arg v "$version" '{version: $v}' > hashes.json
echo "cf: $current -> $version"
