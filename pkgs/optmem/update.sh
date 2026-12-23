#!/usr/bin/env bash
# Bump hashes.json to the head of OptMem's default branch: upstream has no
# releases or tags. The version is that commit's date (UTC). Needs git, jq and
# nix.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

repo=https://github.com/VictorTaelin/OptMem
rev="$(git ls-remote "$repo" HEAD | cut -f1)"
[[ $rev =~ ^[0-9a-f]{40}$ ]] || { echo "optmem: unexpected revision '$rev'" >&2; exit 1; }
# By revision, not version: two commits can share a date.
current="$(jq -r .rev hashes.json)"
[ "$rev" != "$current" ] || { echo "optmem: ${rev:0:7} is latest"; exit 0; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
git init -q --bare "$tmp"
git -C "$tmp" fetch -q --depth 1 "$repo" "$rev"
date="$(TZ=UTC git -C "$tmp" log -1 --date=format-local:%Y-%m-%d --format=%cd FETCH_HEAD)"
version="0-unstable-$date"
check_version optmem "$version" '^0-unstable-[0-9]{4}-[0-9]{2}-[0-9]{2}$'

base="https://raw.githubusercontent.com/VictorTaelin/OptMem/$rev"
memo="$(prefetch "$base/memo")"
tests="$(prefetch "$base/test.py")"

jq -n --arg v "$version" --arg r "$rev" --arg m "$memo" --arg t "$tests" \
  '{version: $v, rev: $r, hashes: {memo: $m, test: $t}}' > hashes.json
echo "optmem: ${current:0:7} -> ${rev:0:7}"
