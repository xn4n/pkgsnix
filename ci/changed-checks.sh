#!/usr/bin/env bash
# Prints the checks of <system> whose derivation differs from those at every
# <rev> (git revisions, such as origin/main), one name per line: what a
# change needs built on that system, the packages it takes as arguments
# included. Without a <rev>, prints them all; one whose checks don't
# evaluate counts for nothing.
# Every check's derivation is evaluated either way, so an evaluation error
# fails the script. Formatting and lint run once in check.yml's quality
# job, separately from per-system builds. Evaluation only: any system
# can run it for any other (ci/check-plan.sh does, on Linux). Needs git, jq
# and nix.
set -euo pipefail
cd "$(dirname "$0")/.."
system=$1
shift

drvs() {
  nix eval --json "$1#checks.$system" \
    --apply 'cs: builtins.mapAttrs (n: c: c.drvPath) (removeAttrs cs [ "formatting" "lint" ])'
}

# The checks still to build, with their derivations. shallow=1 also takes a
# shallow clone.
left="$(drvs "git+file://$PWD")"
for rev in "$@"; do
  [ "$left" != '{}' ] || break
  passed="$(drvs "git+file://$PWD?shallow=1&rev=$(git rev-parse "$rev")")" ||
    { echo "warning: checks at $rev don't evaluate; ignoring it" >&2; continue; }
  left="$(jq -cn --argjson l "$left" --argjson p "$passed" \
    '$l | with_entries(select($p[.key] != .value))')"
done
jq -r 'keys[]' <<<"$left"
