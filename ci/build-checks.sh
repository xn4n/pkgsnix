#!/usr/bin/env bash
# Build the space-separated checks planned for a system.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SYSTEM:?}" "${CHECKS:?}"

read -r -a checks <<<"$CHECKS"
installables=()
for check in "${checks[@]}"; do
  installables+=(".#checks.$SYSTEM.\"$check\"")
done
nix build --no-link --keep-going -L "${installables[@]}"
