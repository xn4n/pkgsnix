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

# Verify the original signed Lite XL bundle with Apple's native verifier,
# outside the Nix sandbox. This also runs on the CircleCI macOS fallback.
if [[ "$SYSTEM" == aarch64-darwin ]]; then
  for check in "${checks[@]}"; do
    case "$check" in
      lite-xl|package:lite-xl)
        app_out="$(nix build --no-link --print-out-paths ".#packages.$SYSTEM.lite-xl")"
        /usr/bin/codesign --verify --deep --strict --verbose=2 "$app_out/Applications/Lite XL.app"
        break
        ;;
    esac
  done
fi
