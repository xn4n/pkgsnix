#!/usr/bin/env bash
# Preflight in the user's Home Manager activation, before the write boundary.
# No signalling, no Apple Events, no interactive prompt on unattended switches.
set -euo pipefail
active=$1
link=$2
policy=$3
probe=${4:-/usr/bin/pgrep}

[[ "$policy" != ignore ]] || exit 0
# No version change: a running app need not be closed on routine rebuilds.
if [[ -L "$link" && -d "$link" ]] && [[ "$(cd -P "$link" && pwd -P)" == "$(cd -P "$active" && pwd -P)" ]]; then
  exit 0
fi

status=0
"$probe" -u "$(id -u)" -x Claude >/dev/null || status=$?
case "$status" in
  0)
    echo "Claude Desktop is still running. Save your work and quit Claude before updating." >&2
    ;;
  1)
    exit 0
    ;;
  *)
    echo "Claude Desktop: could not check whether the app is running." >&2
    ;;
esac
if [[ "$policy" == require-closed ]]; then
  echo "Home Manager activation stopped. Quit Claude and rerun the switch." >&2
  exit 1
fi
echo "Continuing activation (runningAppPolicy = warn). Quit and reopen Claude to use the new version." >&2
