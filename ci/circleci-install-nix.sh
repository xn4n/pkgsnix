#!/usr/bin/env bash
# Installs Determinate Nix on CircleCI's macOS machine, as
# .github/actions/nix does on a GitHub runner: the installer release that
# action pins, its diagnostics off, then the daemon's telemetry off. The
# installer is checked against a pinned hash; Dependabot does not bump it, so
# version and hash follow the action's by hand.
set -euo pipefail
cd "$(dirname "$0")/.."

version=v3.24.5
sha256=77baae9ff4aba160439b2d45c935adca9c50d5fcdd847602fa9cebeb90ea2321

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 -o "$tmp/nix-installer" \
  "https://github.com/DeterminateSystems/nix-installer/releases/download/$version/nix-installer-aarch64-darwin"
echo "$sha256  $tmp/nix-installer" | shasum -a 256 -c -
chmod +x "$tmp/nix-installer"
"$tmp/nix-installer" install macos --determinate --no-confirm --diagnostic-endpoint ""

# shellcheck disable=SC1091 # Made by the installer.
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
ci/determinate-telemetry-off.sh
