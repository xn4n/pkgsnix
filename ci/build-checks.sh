#!/usr/bin/env bash
# Build the space-separated checks planned for a system.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SYSTEM:?}" "${CHECKS:?}"

read -r -a checks <<<"$CHECKS"
installables=()
for check in "${checks[@]}"; do
  if [[ "$check" == package:* ]]; then
    installables+=(".#packages.$SYSTEM.\"${check#package:}\"")
  elif [[ "$check" == chatgpt-coexistence ]]; then
    installables+=(".#packages.$SYSTEM.chatgpt.tests.coexistence")
  else
    installables+=(".#checks.$SYSTEM.\"$check\"")
  fi
done
nix build --no-link --keep-going -L "${installables[@]}"

# Draft-only experiment; run outside the Nix sandbox on the disposable Mac.
if [[ "$SYSTEM" == aarch64-darwin && " $CHECKS " =~ (^|[[:space:]])(package:)?claude-desktop([[:space:]]|$) ]]; then
  bash ci/claude-desktop-link-smoke.sh
fi
