#!/usr/bin/env bash
# Runner-side smoke test: no Aqua session and no existing Rex profile needed.
set -euo pipefail

pkg="$(nix build --no-link --print-out-paths .#rex-app)"
cli="$pkg/bin/rex"
helper="$pkg/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
tmp="$(mktemp -d /tmp/rex-smoke.XXXXXX)"
pid=
# Invoked indirectly by the EXIT trap.
# shellcheck disable=SC2329
cleanup() {
  if [ -n "$pid" ]; then
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  fi
  rm -rf "$tmp"
}
trap 'cleanup' EXIT

# Ignore any existing configuration, agent socket, remote server or data.
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data"
export XDG_STATE_HOME="$tmp/state" REX_RUNTIME_DIR="$tmp/run"
unset REX_SERVER REX_CONFIG REX_CLIENT SSH_AUTH_SOCK
mkdir -p "$HOME" "$REX_RUNTIME_DIR"
endpoint="unix://$tmp/rex.sock"

"$helper" version >"$tmp/helper.version"
"$cli" version >"$tmp/cli.version"
cmp "$tmp/helper.version" "$tmp/cli.version"
test "$(ls -1 "$pkg/bin")" = rex
"$cli" server run --listen "$endpoint" --state-dir "$tmp/server" --restore=false >"$tmp/server.log" 2>&1 &
pid=$!

# Disallow autostart so the client cannot create another local server.
for ((try = 0; try < 30; try++)); do
  if ! kill -0 "$pid" 2>/dev/null; then
    break
  fi
  if [ -S "$tmp/rex.sock" ] &&
    "$cli" --server "$endpoint" --autostart=false --timeout 2s api call server.status >"$tmp/status" 2>"$tmp/client.log"; then
    ps -p "$pid" -o command= | grep -F -- "$helper server run"
    cat "$tmp/cli.version"
    echo "Single bundled Rex server responded on its isolated socket."
    exit 0
  fi
  sleep 1
done
cat "$tmp/server.log" >&2
if [ -f "$tmp/client.log" ]; then
  cat "$tmp/client.log" >&2
fi
exit 1
