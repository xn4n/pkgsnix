#!/usr/bin/env bash
# The platform-specific releases share one package and one update proposal.
set -euo pipefail
cd "$(dirname "$0")"
./update-linux.sh
./app/update.sh
