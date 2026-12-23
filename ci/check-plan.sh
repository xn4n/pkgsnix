#!/usr/bin/env bash
# Plans check.yml's builds. Writes the changed macOS check names and a JSON
# Linux matrix to GitHub Actions outputs. Each Linux entry includes its
# system, runner and check names. Lint and formatting run in the quality job.
# Evaluation only. Needs gh, git, jq and nix.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GH_REPO:?}"

# The macOS runner is set in check.yml. Linux uses a per-system matrix.
runners=(
  "aarch64-darwin"
  "x86_64-linux ubuntu-latest"
  "aarch64-linux ubuntu-24.04-arm"
)

# The baseline: the newest successful Check of an ancestor of HEAD, from this
# repository (not a fork). Its run built every check that differed from its
# own baseline, on every system, so all checks at that commit passed, and
# a check whose derivation is unchanged since needs no new build. A push or
# dispatch run built the commit it reports; so does a pull_request run,
# whose check.yml checks out the head rather than GitHub's merge commit.
# A run qualifies by its "Validate all systems" job: one whose macOS checks
# passed on CircleCI, after GitHub had no runner for them, does not itself
# end as a success.
base=""
reason="no successful ancestor found"
# Runs are listed by conclusion, so that many failed ones do not push the
# successful ones out of the listing; the highest id is the newest.
runs_ended() {
  gh api "repos/$GH_REPO/actions/workflows/check.yml/runs?status=$1&per_page=100" \
    --jq ".workflow_runs[] | select(.head_repository.full_name == \"$GH_REPO\")
      | select(.event == \"push\" or .event == \"workflow_dispatch\" or .event == \"pull_request\")
      | \"\(.id) \(.head_sha) \(.conclusion)\""
}
if ! candidates="$(runs_ended success && runs_ended failure && runs_ended cancelled)"; then
  reason="workflow run lookup failed"
  candidates=""
fi
validated() {
  gh api --paginate "repos/$GH_REPO/actions/runs/$1/jobs" \
    --jq '.jobs[] | select(.name == "Validate all systems") | .conclusion' | grep -qx success
}
while read -r id rev conclusion; do
  git merge-base --is-ancestor "$rev" HEAD 2>/dev/null || continue
  if [ "$conclusion" = success ] || validated "$id"; then
    base=$rev
    break
  fi
done < <(sort -rn <<<"$candidates")
# Changes to the check machinery must exercise the builds too, even when
# package derivations are unchanged (for example a new Nix installer): that
# is check.yml, .circleci/, the Nix setup action (.github/actions/) and ci/. It also
# keeps runs from before check.yml checked out a pull request's head (they
# built a merge commit) from being a baseline.
# The shared files package builds read (verify/, lib) change their
# derivations instead, so only the checks that read them run.
if [ -n "$base" ] && ! git diff --quiet "$base" HEAD -- .github/workflows/check.yml .github/actions .circleci ci/; then
  base=""
  reason="check workflow, Nix setup action or CI scripts changed"
fi
[ -n "$base" ] || echo "Building all checks: $reason"
echo "Baseline: ${base:-none}"

# Evaluation errors fail the job rather than silently skipping checks.
macos_checks=""
linux_matrix='[]'
for entry in "${runners[@]}"; do
  read -r system runner <<<"$entry"
  nix eval --json ".#packages.$system" \
    --apply 'ps: builtins.mapAttrs (n: p: p.drvPath) ps' >/dev/null
  checks="$(ci/changed-checks.sh "$system" "$base" | tr '\n' ' ' | sed 's/ *$//')"
  # Rolling/heavy packages are excluded from flake checks. An update PR
  # must still build its target on every supported platform, also after
  # a rebase. Normal packages are already covered by derivation checks.
  target="${UPDATE_BRANCH:-}"
  if [[ "$target" =~ ^update/([a-zA-Z0-9._+-]+)$ ]]; then
    name="${BASH_REMATCH[1]}"
    package_names="$(nix eval --json ".#packages.$system" --apply builtins.attrNames)"
    check_names="$(nix eval --json ".#checks.$system" --apply builtins.attrNames)"
    if jq -e --arg n "$name" 'index($n) != null' <<<"$package_names" >/dev/null &&
      ! jq -e --arg n "$name" 'index($n) != null' <<<"$check_names" >/dev/null; then
      checks="${checks:+$checks }package:$name"
    fi
  fi
  # Gate desktop updates on the current Codex package, not vice versa.
  # Also test changes to ChatGPT in ordinary PRs (including its test files).
  if [ "$system" = aarch64-darwin ] &&
    { [ "$target" = update/chatgpt ] ||
      { [[ "$target" != update/* ]] &&
        { [[ " $checks " == *" chatgpt "* ]] ||
          { [ -n "$base" ] && ! git diff --quiet "$base" HEAD -- pkgs/chatgpt; }; }; }; }; then
    if nix eval --json ".#packages.$system" --apply builtins.attrNames | jq -e 'index("chatgpt") != null' >/dev/null; then
      checks="${checks:+$checks }chatgpt-coexistence"
    fi
  fi
  echo "To build on $system: ${checks:-nothing}"
  if [ "$system" = aarch64-darwin ]; then
    macos_checks="$checks"
  elif [ -n "$checks" ]; then
    linux_matrix="$(jq -c --arg s "$system" --arg r "$runner" --arg c "$checks" \
      '. + [{system: $s, runner: $r, checks: $c}]' <<<"$linux_matrix")"
  fi
done

printf 'macos_checks=%s\nlinux_matrix=%s\n' "$macos_checks" "$linux_matrix" >>"$GITHUB_OUTPUT"
