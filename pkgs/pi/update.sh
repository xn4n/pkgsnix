#!/usr/bin/env bash
# Follow upstream's published npm release and versioned installer lockfile,
# with the security overrides of security-overrides.json on top.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source-path=SCRIPTDIR source=../../scripts/update-lib.sh
. ../../scripts/update-lib.sh

before="$(jq -r .version hashes.json 2>/dev/null || echo none)"
python3 update.py "$@"
# update.py writes upstream's lock, resolved without the overrides.
[ "$(jq -r .version hashes.json)" = "$before" ] || npm_security_overrides install-lock security-overrides.json
