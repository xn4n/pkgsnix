#!/usr/bin/env bash
# Bump hashes.json to the latest @openai/codex on npm. Each platform's package
# carries its integrity hash in the registry, so nothing is downloaded. Needs
# curl and jq.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

registry=https://registry.npmjs.org/@openai/codex
version="$(curl -fsS "$registry/latest" | jq -r '.version // empty')"
check_version codex "$version" '^[0-9]+\.[0-9]+\.[0-9]+$'
skip_if_current codex "$version"

# npm can advertise a version before all its platform tarballs are available.
for target in darwin-arm64 linux-x64 linux-arm64; do
  metadata="$(curl -sS -w '\n%{http_code}' "$registry/$version-$target")"
  status="${metadata##*$'\n'}"
  if [[ "$status" == 404 ]]; then
    echo "codex: waiting for npm metadata for $version-$target"
    exit 0
  fi
  [[ "$status" == 200 ]] || { echo "codex: npm metadata returned HTTP $status for $target" >&2; exit 1; }
  dist="${metadata%$'\n'*}"
  tarball="$registry/-/codex-$version-$target.tgz"
  status="$(curl -sSLI -o /dev/null -w '%{http_code}' "$tarball")"
  if [[ "$status" == 404 ]]; then
    echo "codex: waiting for the npm tarball for $version-$target"
    exit 0
  fi
  [[ "$status" == 200 ]] || { echo "codex: npm tarball returned HTTP $status for $target" >&2; exit 1; }
  hash="$(jq -er '.dist.integrity | strings | select(startswith("sha512-"))' <<<"$dist")"
  case "$target" in
    darwin-arm64) darwin_arm64="$hash" ;;
    linux-x64) linux_x64="$hash" ;;
    linux-arm64) linux_arm64="$hash" ;;
  esac
done

jq -n --arg v "$version" --arg d "$darwin_arm64" --arg l "$linux_x64" --arg a "$linux_arm64" \
  '{version: $v, hashes: {"aarch64-darwin": $d, "x86_64-linux": $l, "aarch64-linux": $a}}' > hashes.json
echo "codex: $current -> $version"
