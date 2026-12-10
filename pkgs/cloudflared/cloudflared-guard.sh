#!/usr/bin/env bash
set -euo pipefail

deny() {
  echo "cloudflared: updates and service installation are managed through Nix" >&2
  exit 1
}

# Commands after one of these entry points belong to that command, not to
# the top-level CLI. For example, a tunnel may be named "update".
toplevel=1
case "${1-}" in
  tunnel | access | login | version | tail | management | proxy-dns | help)
    toplevel=0
    ;;
esac
service=0
for arg in "$@"; do
  case "$arg" in
    --no-autoupdate=true | -no-autoupdate=true) ;;
    --no-autoupdate=* | -no-autoupdate=*) deny ;;
    update) if (( toplevel )); then deny; fi ;;
    service) if (( toplevel )); then service=1; fi ;;
    install) if (( service )); then deny; fi ;;
  esac
done

export NO_AUTOUPDATE=true
exec @REAL@ "$@"
