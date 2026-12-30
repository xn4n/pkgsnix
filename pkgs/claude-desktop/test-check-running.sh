#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir "$scratch/old" "$scratch/new"
ln -s "$scratch/old" "$scratch/link"
printf '#!%s\n' "$BASH" >"$scratch/probe"
cat >>"$scratch/probe" <<'MOCK'
set -euo pipefail
[[ "$1" == -u && "$2" == "$(id -u)" && "$3" == -x && "$4" == Claude ]]
exit "${PROBE_STATUS:?}"
MOCK
chmod +x "$scratch/probe"
script="$(dirname "$0")/check-running.sh"
# Updated link with running app: fail closed, or warn and continue.
export PROBE_STATUS=0
if bash "$script" "$scratch/new" "$scratch/link" require-closed "$scratch/probe" >"$scratch/out" 2>&1; then
  echo "Expected require-closed to stop activation" >&2
  exit 1
fi
grep -q 'activation stopped' "$scratch/out"
bash "$script" "$scratch/new" "$scratch/link" warn "$scratch/probe" >"$scratch/out" 2>&1
grep -q 'Continuing activation' "$scratch/out"
bash "$script" "$scratch/new" "$scratch/link" ignore "$scratch/probe" >"$scratch/out" 2>&1
[[ ! -s "$scratch/out" ]]
# Same current app: no quit requirement on an unrelated switch.
bash "$script" "$scratch/old" "$scratch/link" require-closed "$scratch/probe" >"$scratch/out" 2>&1
[[ ! -s "$scratch/out" ]]
# Not running: update proceeds.
export PROBE_STATUS=1
bash "$script" "$scratch/new" "$scratch/link" require-closed "$scratch/probe" >"$scratch/out" 2>&1
[[ ! -s "$scratch/out" ]]
# Failed process probe: fail closed under the strict policy.
export PROBE_STATUS=2
if bash "$script" "$scratch/new" "$scratch/link" require-closed "$scratch/probe" >"$scratch/out" 2>&1; then
  echo "Expected strict preflight to fail when the probe fails" >&2
  exit 1
fi
grep -q 'could not check' "$scratch/out"
[[ "$(readlink "$scratch/link")" == "$scratch/old" ]]
echo "Claude Desktop running-app preflight tests passed."
