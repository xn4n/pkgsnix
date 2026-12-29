#!/usr/bin/env bash
# Bump the upstream stable channel release from its manifest and checksums.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

manifest_url="https://dl.earendil.com/pi-roam/stable/manifest.json"
base_url="https://dl.earendil.com/pi-roam/stable/files"

manifest="$(curl -fsSL "$manifest_url")"
format="$(jq -er '.format' <<<"$manifest")"
[ "$format" = "2" ] || { echo "pi-roam: unexpected manifest format '$format'" >&2; exit 1; }

version="$(jq -er '.build' <<<"$manifest")"
check_version pi-roam "$version" '^[0-9]{12}$'
skip_if_current pi-roam "$version"

sha="$(jq -er '.sha' <<<"$manifest")"
node_version="$(jq -er '.node | ltrimstr("v")' <<<"$manifest")"
check_version pi-roam "$node_version"
pi_env_version="$(jq -er '.piEnv' <<<"$manifest")"
check_version pi-roam "$pi_env_version" '^[0-9]+\.[0-9]+\.[0-9]+-build\.[0-9]{12}$'

roam_file="$(jq -er '.pieces["pi-roam"].file' <<<"$manifest")"
roam_sha256="$(jq -er '.pieces["pi-roam"].sha256' <<<"$manifest")"
roam_hash="$(prefetch "$base_url/$roam_file" "$roam_sha256")"

declare -A platform_map=(
  [aarch64-darwin]=darwin-arm64
  [aarch64-linux]=linux-arm64
  [x86_64-linux]=linux-x64
)

node_json='{}'
pi_env_json='{}'
for nix_sys in aarch64-darwin aarch64-linux x86_64-linux; do
  up_sys="${platform_map[$nix_sys]}"
  nf="$(jq -er --arg s "$up_sys" '.pieces.node[$s].file' <<<"$manifest")"
  ns="$(jq -er --arg s "$up_sys" '.pieces.node[$s].sha256' <<<"$manifest")"
  nh="$(prefetch "$base_url/$nf" "$ns")"
  node_json="$(jq --arg k "$nix_sys" --arg f "$nf" --arg h "$nh" '. + {($k): {file: $f, hash: $h}}' <<<"$node_json")"
done

# pi-env for every system upstream has: the server puts it on SSH hosts.
pi_env_systems="$(jq -er '.pieces.piEnv | keys[]' <<<"$manifest")"
for up_sys in "${platform_map[@]}"; do
  grep -qxF "$up_sys" <<<"$pi_env_systems" ||
    { echo "pi-roam: no pi-env for $up_sys" >&2; exit 1; }
done
for up_sys in $pi_env_systems; do
  check_version pi-roam "$up_sys" '^[a-z]+-(arm64|x64)$'
  ef="$(jq -er --arg s "$up_sys" '.pieces.piEnv[$s].file' <<<"$manifest")"
  es="$(jq -er --arg s "$up_sys" '.pieces.piEnv[$s].sha256' <<<"$manifest")"
  eh="$(prefetch "$base_url/$ef" "$es")"
  pi_env_json="$(jq --arg k "$up_sys" --arg f "$ef" --arg h "$eh" '. + {($k): {file: $f, hash: $h}}' <<<"$pi_env_json")"
done

jq -n \
  --arg version "$version" \
  --arg sha "$sha" \
  --arg nodeVersion "$node_version" \
  --arg piEnvVersion "$pi_env_version" \
  --arg roamFile "$roam_file" \
  --arg roamHash "$roam_hash" \
  --argjson node "$node_json" \
  --argjson piEnv "$pi_env_json" \
  '{
    version: $version,
    sha: $sha,
    nodeVersion: $nodeVersion,
    piEnvVersion: $piEnvVersion,
    roam: { file: $roamFile, hash: $roamHash },
    node: $node,
    piEnv: $piEnv
  }' > hashes.json
