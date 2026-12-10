#!/usr/bin/env bash
# Pin the latest official Cloudflare Tunnel binaries with the release digests.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest cloudflared cloudflare/cloudflared '^[0-9]{4}\.[0-9]+\.[0-9]+$')"
skip_if_current cloudflared "$version"

base="https://github.com/cloudflare/cloudflared/releases/download/$version"
write_hashes "$version" \
  "aarch64-darwin=$base/cloudflared-darwin-arm64.tgz" \
  "aarch64-linux=$base/cloudflared-linux-arm64" \
  "x86_64-linux=$base/cloudflared-linux-amd64"
echo "cloudflared: $current -> $version"
