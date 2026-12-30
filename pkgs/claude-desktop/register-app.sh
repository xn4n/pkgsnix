#!/usr/bin/env bash
# User-session activation only. Restrict cleanup to old store Claude.app paths.
set -euo pipefail

active=$(cd -P "$1" && pwd -P)
link=$2
lsregister=${3:-/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister}

# The activation link must exist and resolve to this exact package. Never
# touch the database if Home Manager failed to install the intended link.
[[ -L "$link" && "$(cd -P "$link" && pwd -P)" == "$active" ]] || {
  echo "Claude Desktop: application link does not resolve to the active package" >&2
  exit 1
}
store=${active%/*/*/*}
is_claude_store_app() {
  local path=$1
  [[ "$path" == "$store/"* ]] || return 1
  local relative=${path#"$store"/}
  [[ "$relative" =~ ^[0-9a-z]{32}-claude-desktop-[^/]+/Applications/Claude\.app$ ]]
}
is_claude_store_app "$active" || {
  echo "Claude Desktop: unexpected store path: $active" >&2
  exit 1
}

# Register the new app before pruning; the old generation remains on disk.
# If registration does not work (e.g. no logged-in user session), leave the
# old records alone and let the activation report a non-fatal warning.
"$lsregister" -f "$link"
dump=$("$lsregister" -dump)
while IFS= read -r path; do
  [[ "$path" != "$active" ]] || continue
  is_claude_store_app "$path" || continue
  # -u may report not found when a stale record has already disappeared.
  "$lsregister" -u "$path" || true
done < <(printf '%s\n' "$dump" | sed -nE 's/^[[:space:]]*path:[[:space:]]+(.*) \(0x[0-9a-f]+\)$/\1/p' | sort -u)
"$lsregister" -f "$link"
