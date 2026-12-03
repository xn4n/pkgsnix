#!/usr/bin/env bash
# Bump hashes.json to the Rex release that upstream's install script picks:
# the newest on the stable channel, or on preview while stable has none. Pins
# that release's copy of upstream's Nix flake (its immutable URL and NAR
# hash), whose terminfo entry, ssh guard and modules the package and modules
# use, and each release archive the flake's sources.json names. The flake's
# sources.json and the release API must agree on the release and on each
# archive's sha256, and each download is checked against it. Needs curl, jq
# and nix.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

api=https://blob.superlogical.com/api/releases/rex
# The API answers 404 for a channel without a release, which is no error
# here: stable has none yet.
for channel in stable preview; do
  release="$(curl -fsL --proto '=https' "$api/$channel")" && break
  release=""
done
[ -n "$release" ] || { echo "rex: no stable or preview release at $api" >&2; exit 1; }

version="$(jq -er .version <<<"$release")"
# 1.2.0 on stable, 0.1.0-preview.23 on preview.
check_version rex "$version" '^[0-9]+\.[0-9]+\.[0-9]+(-preview\.[0-9]+)?$'
skip_if_current rex "$version"
commit="$(jq -er .commit <<<"$release")"
[[ $commit =~ ^[0-9a-f]{40}$ ]] || { echo "rex: unexpected commit '$commit'" >&2; exit 1; }

# The release's own flake URL, which never changes (the channel URL names it
# in a `Link: rel="immutable"` header), unpacked as Nix fetches a flake.
flake_url="https://pkgs.superlogical.com/rex/nix/$channel/$version.tar.gz"
flake="$(nix store prefetch-file --json --unpack "$flake_url")"
flake_hash="$(jq -er .hash <<<"$flake")"
sources="$(jq -er .storePath <<<"$flake")/sources.json"
for file in nixos-module.nix home-manager-module.nix xterm-rex.bin 50-rex.conf; do
  [ -s "$(dirname "$sources")/$file" ] || { echo "rex: $flake_url has no $file" >&2; exit 1; }
done
jq -e --arg c "$channel" --arg v "$version" --arg r "$commit" \
  '.channel == $c and .version == $v and .commit == $r' "$sources" >/dev/null ||
  { echo "rex: $flake_url is not $channel $version ($commit)" >&2; exit 1; }

# Linux archives as tarballs, macOS only as a zip, as upstream's flake picks.
hashes='{}'
for target in aarch64-darwin=darwin-arm64.zip aarch64-linux=linux-arm64.tar.gz x86_64-linux=linux-amd64.tar.gz; do
  system=${target%%=*}
  filename="rex-${target#*=}"
  url="https://blob.superlogical.com/download/rex/$channel/$commit/$filename"
  artifact="$(jq -ec --arg filename "$filename" '.artifacts[] | select(.filename == $filename)' <<<"$release")"
  [ "$(jq -er .downloadUrl <<<"$artifact")" = "$url" ] ||
    { echo "rex: the release API lists another download URL than $url" >&2; exit 1; }
  sha256="$(jq -er .sha256 <<<"$artifact")"
  jq -e --arg s "$system" --arg u "$url" --arg h "$sha256" \
    '.systems[$s].url == $u and .systems[$s].sha256 == $h' "$sources" >/dev/null ||
    { echo "rex: upstream's flake and release API disagree on $system" >&2; exit 1; }
  hash="$(prefetch "$url" "$sha256")"
  hashes="$(jq --arg system "$system" --arg hash "$hash" '. + {($system): $hash}' <<<"$hashes")"
done

jq -n --arg v "$version" --arg c "$channel" --arg r "$commit" \
  --arg fu "$flake_url" --arg fh "$flake_hash" --argjson h "$hashes" \
  '{version: $v, channel: $c, commit: $r, flake: {url: $fu, hash: $fh}, hashes: $h}' > hashes.json
echo "rex: $current -> $version"
