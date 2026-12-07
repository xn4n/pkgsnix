#!/usr/bin/env bash
# Bump hashes.json to the latest Homebrew release. Needs gh, jq and nix.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

version="$(gh_latest brew Homebrew/brew)"
skip_if_current brew "$version"

# The release's source archive, as fetchFromGitHub unpacks it.
src="$(nix flake prefetch --json "github:Homebrew/brew/$version" | jq -er .hash)"
jq -n --arg v "$version" --arg h "$src" '{version: $v, hashes: {src: $h}}' > hashes.json
echo "brew: $current -> $version"
