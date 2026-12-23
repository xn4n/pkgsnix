#!/usr/bin/env bash
# Installs Determinate Nix on CircleCI's macOS machine, as
# .github/actions/nix does on a GitHub runner: the installer release that
# action pins, its diagnostics off, then the daemon's telemetry off. The
# installer is checked against a pinned hash; Dependabot does not bump it, so
# version and hash follow the action's by hand.
set -euo pipefail
cd "$(dirname "$0")/.."

version=v3.25.0
sha256=275c0a23ecad306d7a27628c6668b9470d6db1d22220180d1b39cbfb0d8231ab

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 -o "$tmp/nix-installer" \
  "https://github.com/DeterminateSystems/nix-installer/releases/download/$version/nix-installer-aarch64-darwin"
echo "$sha256  $tmp/nix-installer" | shasum -a 256 -c -
chmod +x "$tmp/nix-installer"
"$tmp/nix-installer" install macos --determinate --no-confirm --diagnostic-endpoint ""

# For this script and, through CircleCI's $BASH_ENV, every later step. The
# installer's nix-daemon.sh adds nothing in a shell that inherited its guard
# variable.
export PATH="/nix/var/nix/profiles/default/bin:$PATH"
# shellcheck disable=SC2016 # Expanded by each step's shell.
echo 'export PATH="/nix/var/nix/profiles/default/bin:$PATH"' >>"${BASH_ENV:?}"
ci/determinate-telemetry-off.sh
