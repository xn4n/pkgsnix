#!/usr/bin/env bash
# Plans check.yml's builds. Writes the changed macOS check names and a JSON
# Linux matrix to GitHub Actions outputs. Each Linux entry includes its
# system, runner and check names. Lint and formatting run in the quality job.
# Evaluation only. Needs gh, git, jq and nix.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GH_REPO:?}"

# Temporary, draft-only CI experiment: test just Claude Desktop on macOS.
if [[ "${UPDATE_BRANCH:-}" == experiment/claude-desktop-store-links ]]; then
  printf 'macos_checks=claude-desktop\nlinux_matrix=[]\n' >>"$GITHUB_OUTPUT"
  exit 0
fi

# The macOS runner is set in check.yml. Linux uses a per-system matrix.
runners=(
  "aarch64-darwin"
  "x86_64-linux ubuntu-latest"
  "aarch64-linux ubuntu-24.04-arm"
)

# The baselines: commits at which every check passed. A Check run builds each
# check that differs from its own baselines, on every system, so after a
# successful one all checks at its commit have passed, and a check with the
# same derivation at any of them needs no new build. A push or dispatch run
# built the commit it reports; so does a pull_request run, whose check.yml
# checks out the head rather than GitHub's merge commit.
# Up to three, each the newest of its kind, as they cover different checks:
#   ancestor  of HEAD: most often main as this branch found it
#   branch    this branch's last run, also when a rebase replaced its commit
#   main      what landed there, for a branch whose own run is its newest
#             ancestor
# A pull request lands on main as a squashed commit that no run reports: a
# run of a commit with the very same files (its tree) counts for it.
# Only runs of this repository count (not a fork's), and only those with the
# same check machinery as HEAD: check.yml, .circleci/, the Nix setup action
# (.github/actions/) and ci/. A change to it must exercise the builds too,
# even when package derivations are unchanged (for example a new Nix
# installer). That also leaves out runs from before check.yml checked out a
# pull request's head (they built a merge commit). The shared files package
# builds read (verify/, lib) change their derivations instead, so only the
# checks that read them run.
branch="${UPDATE_BRANCH:-}"
# Runs are listed by conclusion, so that many failed ones do not push the
# successful ones out of the listing; the highest id is the newest.
runs_ended() {
  gh api "repos/$GH_REPO/actions/workflows/check.yml/runs?status=$1&per_page=100" \
    --jq ".workflow_runs[] | select(.head_repository.full_name == \"$GH_REPO\")
      | select(.event == \"push\" or .event == \"workflow_dispatch\" or .event == \"pull_request\")
      | \"\(.id) \(.head_sha) \(.head_commit.tree_id) \(.conclusion) \(.head_branch)\""
}
if ! candidates="$(runs_ended success && runs_ended failure && runs_ended cancelled)"; then
  echo "::warning::Could not list the earlier Check runs"
  candidates=""
fi
# A run counts by its "Validate all systems" job: one whose macOS checks
# passed on CircleCI, after GitHub had no runner for them, does not itself
# end as a success, nor does one that its own rebase cancelled.
validated() {
  gh api --paginate "repos/$GH_REPO/actions/runs/$1/jobs" \
    --jq '.jobs[] | select(.name == "Validate all systems") | .conclusion' | grep -qx success
}
# A commit that a rebase replaced is on no branch: fetch it by its hash.
have() { git cat-file -e "$1^{commit}" 2>/dev/null || git fetch -q origin "$1" 2>/dev/null; }
same_machinery() {
  git diff --quiet "$1" HEAD -- .github/workflows/check.yml .github/actions .circleci ci/
}
declare -A baseline=() landed=()
while read -r tree rev; do
  landed[$tree]="${landed[$tree]:-$rev}"
done < <(git log --format='%T %H' HEAD origin/main)
while read -r id rev tree conclusion head_branch; do
  [ -n "$id" ] || continue
  rev="${landed[$tree]:-$rev}"
  kinds=()
  [ -n "${baseline[branch]:-}" ] || [ "$head_branch" != "$branch" ] || kinds+=(branch)
  [ -n "${baseline[ancestor]:-}" ] || ! git merge-base --is-ancestor "$rev" HEAD 2>/dev/null || kinds+=(ancestor)
  [ -n "${baseline[main]:-}" ] || ! git merge-base --is-ancestor "$rev" origin/main 2>/dev/null || kinds+=(main)
  [ ${#kinds[@]} -gt 0 ] || continue
  if ! have "$rev" || ! same_machinery "$rev"; then continue; fi
  if [ "$conclusion" != success ] && ! validated "$id"; then continue; fi
  for kind in "${kinds[@]}"; do baseline[$kind]=$rev; done
  [ ${#baseline[@]} -lt 3 ] || break
done < <(sort -rn <<<"$candidates")
base="${baseline[ancestor]:-}"
revs=()
for kind in ancestor branch main; do
  rev="${baseline[$kind]:-}"
  echo "Baseline ($kind): ${rev:-none}"
  [ -z "$rev" ] || [[ " ${revs[*]} " == *" $rev "* ]] || revs+=("$rev")
done
[ ${#revs[@]} -gt 0 ] || echo "Building all checks: no successful run with this check machinery"

# Whether the output of packages.<system>.<attr>, which no check covers,
# passed in this update branch's last run: every run of the branch builds it.
passed_on_branch() {
  local rev="${baseline[branch]:-}" now
  [ -n "$rev" ] || return 1
  now="$(nix eval --raw ".#packages.$1.drvPath")" || return 1
  [ "$now" = "$(nix eval --raw "git+file://$PWD?shallow=1&rev=$rev#packages.$1.drvPath" 2>/dev/null)" ]
}

# plan_system SYSTEM FILE: writes the checks to build on SYSTEM to FILE.
plan_system() {
  local system=$1 checks target name package_names check_names
  nix eval --json ".#packages.$system" \
    --apply 'ps: builtins.mapAttrs (n: p: p.drvPath) ps' >/dev/null
  checks="$(ci/changed-checks.sh "$system" "${revs[@]}" | tr '\n' ' ' | sed 's/ *$//')"
  # Rolling/heavy packages are excluded from flake checks. An update PR
  # must still build its target on every supported platform, unless its last
  # run built the same derivation. Normal packages are already covered by
  # derivation checks.
  target="${UPDATE_BRANCH:-}"
  if [[ "$target" =~ ^update/([a-zA-Z0-9._+-]+)$ ]]; then
    name="${BASH_REMATCH[1]}"
    package_names="$(nix eval --json ".#packages.$system" --apply builtins.attrNames)"
    check_names="$(nix eval --json ".#checks.$system" --apply builtins.attrNames)"
    if jq -e --arg n "$name" 'index($n) != null' <<<"$package_names" >/dev/null &&
      ! jq -e --arg n "$name" 'index($n) != null' <<<"$check_names" >/dev/null &&
      ! passed_on_branch "$system.\"$name\""; then
      checks="${checks:+$checks }package:$name"
    fi
  fi
  # Gate desktop updates on the current Codex package, not vice versa.
  # Also test changes to ChatGPT in ordinary PRs (including its test files).
  if [ "$system" = aarch64-darwin ] &&
    { { [ "$target" = update/chatgpt ] && ! passed_on_branch "$system.chatgpt.tests.coexistence"; } ||
      { [[ "$target" != update/* ]] &&
        { [[ " $checks " == *" chatgpt "* ]] ||
          [ -z "$base" ] || ! git diff --quiet "$base" HEAD -- pkgs/chatgpt; }; }; }; then
    if nix eval --json ".#packages.$system" --apply builtins.attrNames | jq -e 'index("chatgpt") != null' >/dev/null; then
      checks="${checks:+$checks }chatgpt-coexistence"
    fi
  fi
  printf '%s' "$checks" >"$2"
}

# The systems evaluate side by side, at some 2 GB of memory each. Evaluation
# errors fail the job rather than silently skipping checks.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
declare -A pids=()
for entry in "${runners[@]}"; do
  read -r system _ <<<"$entry"
  (plan_system "$system" "$tmp/$system") >"$tmp/$system.log" 2>&1 &
  pids[$system]=$!
done
macos_checks=""
linux_matrix='[]'
failed=0
for entry in "${runners[@]}"; do
  read -r system runner <<<"$entry"
  status=0
  wait "${pids[$system]}" || status=$?
  cat "$tmp/$system.log"
  if [ "$status" != 0 ]; then
    echo "::error::Could not plan the checks of $system"
    failed=1
    continue
  fi
  checks="$(cat "$tmp/$system")"
  echo "To build on $system: ${checks:-nothing}"
  if [ "$system" = aarch64-darwin ]; then
    macos_checks="$checks"
  elif [ -n "$checks" ]; then
    linux_matrix="$(jq -c --arg s "$system" --arg r "$runner" --arg c "$checks" \
      '. + [{system: $s, runner: $r, checks: $c}]' <<<"$linux_matrix")"
  fi
done
[ "$failed" = 0 ] || exit 1

printf 'macos_checks=%s\nlinux_matrix=%s\n' "$macos_checks" "$linux_matrix" >>"$GITHUB_OUTPUT"
