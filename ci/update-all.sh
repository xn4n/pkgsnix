#!/usr/bin/env bash
# Propose every update on update/<name>, never directly on main.
# Linux owns packages that build there and weekly inputs; macOS owns
# macOS-only packages. Check validates and serializes publication.
# PACKAGES limits updates; ON_REQUEST lists packages skipped by default.
# Needs gh, git, jq and nix.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${UPDATE_SYSTEM:?}"
ON_REQUEST="${ON_REQUEST:-}"
PACKAGES="${PACKAGES:-}"

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

# git with gh's credential helper, which hands git $GH_TOKEN (or gh's own
# login): update.yml's checkout keeps no token, so later steps and actions'
# post steps can't read one from .git/config.
git_auth() { git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }

attrs() { nix eval --json ".#packages.$1" --apply builtins.attrNames | jq -r '.[]'; }
linux="$(attrs x86_64-linux)"
darwin="$(attrs aarch64-darwin)"

# Whether <name> is this system's to update: Linux takes everything that
# builds there, macOS what builds nowhere else.
ours() {
  local name=$1
  case $UPDATE_SYSTEM in
    x86_64-linux) grep -qxF -- "$name" <<<"$linux" ;;
    aarch64-darwin) grep -qxF -- "$name" <<<"$darwin" && ! grep -qxF -- "$name" <<<"$linux" ;;
    *) echo "unknown UPDATE_SYSTEM $UPDATE_SYSTEM" >&2; exit 1 ;;
  esac
}

# Rex shares a source directory, but its app and server have separate pins,
# update scripts and PRs.
package_dir() {
  case $1 in
    rex-app) echo pkgs/rex/app ;;
    *) echo "pkgs/$1" ;;
  esac
}

# Keep Rex's server updates from staging, comparing or discarding app files.
paths() {
  case $1 in
    nixpkgs) echo flake.lock ;;
    rex) echo pkgs/rex/hashes.json ;;
    *) package_dir "$1" ;;
  esac
}

# The body of <name>'s pull request, for a reviewer: the versions, where
# upstream says what changed (meta.changelog, else meta.homepage), and the
# files the update touches. Read before the update is committed.
describe() {
  local name=$1 old=$2 new=$3 link
  link="$(nix eval --raw ".#packages.$UPDATE_SYSTEM.\"$name\".meta" \
    --apply 'm: m.changelog or m.homepage or ""' 2>/dev/null || true)"
  printf 'Updates %s from %s to %s.\n' "\`$name\`" "${old:-nothing}" "$new"
  [ -z "$link" ] || printf '\nUpstream: %s\n' "$link"
  # git status, not git diff: it lists the files an update adds too.
  printf '\nChanged files:\n\n%s\n%s\n%s\n' '```' "$(git status --short -- "$(paths "$name")")" '```'
}

# Publish the proposal with a lease, not an unconditional force push.
# Check handles a stale base and validates the rebased head.
propose() {
  local name=$1 title=$2 branch="update/$1" commit_sha remote expected
  if ! remote="$(git_auth ls-remote origin "refs/heads/$branch")"; then
    echo "::error::$name: could not read proposal ref"
    discard "$name"; failed=1; return 0
  fi
  expected="${remote%%[[:space:]]*}"
  git add -A -- "$(paths "$name")"
  git commit -qm "$title"
  commit_sha="$(git rev-parse HEAD)"
  if ! git_auth push -q --force-with-lease="refs/heads/$branch:$expected" origin "HEAD:refs/heads/$branch"; then
    echo "::warning::$name: proposal moved; retry on the next Update run"
    git reset -q --hard HEAD~1
    failed=1; return 0
  fi
  git reset -q --hard HEAD~1
  if [ "$(gh pr view "$branch" --json state -q .state 2>/dev/null)" = OPEN ]; then
    gh pr edit "$branch" --title "$title" --body "$body" >/dev/null
  else
    gh pr create --head "$branch" --base main --title "$title" --body "$body" ||
      { echo "::error::$name: could not open a pull request (Settings → Actions → allow GitHub Actions to create pull requests)"; failed=1; }
  fi
  gh workflow run check.yml --ref "$branch" ||
    { echo "::error::$name: could not start check.yml on $branch"; failed=1; }
  proposals+=("$branch $commit_sha")
}

# The proposed commits ("<branch> <sha>"), whose pull_request runs that wait
# for approval ci/drop-approval-runs.sh deletes at the end: GitHub fails them
# once the pull request merges, and mails the failure. The dispatched
# check.yml checks and merges the update instead.
proposals=()

# Whether update/<name> already holds exactly this update, on top of main: a
# branch that main has moved past is proposed again, as check.yml's merge job
# merges only a head that contains main.
proposed() {
  git_auth fetch -q origin "update/$1" 2>/dev/null || return 1
  git merge-base --is-ancestor origin/main FETCH_HEAD &&
    git diff --quiet FETCH_HEAD -- "$(paths "$1")" &&
    [ -z "$(git ls-files --others --exclude-standard -- "$(paths "$1")")" ]
}

# Drops what a failed update left behind.
discard() { git checkout -q -- "$(paths "$1")"; git clean -fdq -- "$(paths "$1")"; }

# Deletes <name>'s build and download from the store again when checks leave
# it out (flake.nix: rolling and heavy, such as the Office apps with ~4 GB
# each), so the store the macOS job caches between runs (update.yml) keeps
# what the checks need rather than these. A failure is only a warning.
forget() {
  local name=$1 attr=".#packages.$UPDATE_SYSTEM.\"$1\"" paths
  [ "$name" != nixpkgs ] || return 0
  [ "$(nix eval ".#checks.$UPDATE_SYSTEM" --apply "cs: cs ? \"$name\"")" = false ] || return 0
  paths="$(nix eval --raw "$attr" \
    --apply 'p: toString (map (o: builtins.getAttr o p) p.outputs ++ [ (p.src or "") ])' 2>/dev/null)" ||
    return 0
  local present=() path
  for path in $paths; do [ ! -e "$path" ] || present+=("$path"); done
  [ ${#present[@]} = 0 ] || nix store delete "${present[@]}" ||
    echo "::warning::$name: could not delete its build from the store"
}

# Build the package on its owning platform, then propose it.
# Check validates dependent derivations and other affected platforms.
land() {
  local name=$1 title=$2
  if proposed "$name"; then
    local branch="update/$name" head status
    # An unchanged proposal can outlive a failed or cancelled Check run.
    head="$(git rev-parse FETCH_HEAD)"
    if ! status="$(gh run list --workflow check.yml --branch "$branch" --commit "$head" \
      --event workflow_dispatch --limit 1 --json status,conclusion \
      --jq '.[0] | if . == null then "missing" elif .status == "completed" then .conclusion else "active" end')"; then
      echo "::error::$name: could not inspect Check runs on $branch"
      failed=1
    elif [[ "$status" != active && ( "$name" != chatgpt || "$status" != success ) ]]; then
      gh workflow run check.yml --ref "$branch" ||
        { echo "::error::$name: could not restart check.yml on $branch"; failed=1; }
    fi
    discard "$name"; return 0
  fi
  if [ "$name" != nixpkgs ] && ! nix build --no-link -L ".#packages.$UPDATE_SYSTEM.\"$name\""; then
    echo "::error::$name failed to build after update"
    forget "$name"; discard "$name"; failed=1; return 0
  fi
  forget "$name"
  propose "$name" "$title"
}

# Ends every pull request body.
footer="Proposed by the Update workflow on $UPDATE_SYSTEM; Check validates affected systems and publishes the checked head through the main queue."

failed=0
for script in pkgs/*/update.sh pkgs/rex/app/update.sh; do
  case $script in
    pkgs/rex/app/update.sh) name=rex-app ;;
    *) name="$(basename "$(dirname "$script")")" ;;
  esac
  if [ -n "$PACKAGES" ]; then
    [[ " $PACKAGES " == *" $name "* ]] || continue
  elif [[ " $ON_REQUEST " == *" $name "* ]]; then
    echo "$name: updated on request only (ON_REQUEST)"; continue
  fi
  ours "$name" || continue
  # A failing script (upstream down, unexpected data) skips only its own
  # package.
  if ! "$script"; then
    echo "::error::$name: update.sh failed"
    discard "$name"; failed=1; continue
  fi
  [ -n "$(git status --porcelain -- "$(paths "$name")")" ] || continue
  pin="$(package_dir "$name")/hashes.json"
  version="$(jq -r .version "$pin" 2>/dev/null || echo new)"
  old="$(git show "HEAD:$pin" 2>/dev/null | jq -r '.version // empty' || true)"
  body="$(describe "$name" "$old" "$version")"
  if [[ "$name" == chatgpt ]]; then
    body+=$'\n'"Built by the Update workflow; check.yml validates the build. Merge manually after testing coexistence with the current Codex CLI and daemon."
  else
    body+=$'\n'"$footer"
  fi
  land "$name" "Update $name to v$version"
done

# nixpkgs, which every package's libraries and tools come from, with the
# nix-darwin, Home Manager and Determinate the module checks evaluate against
# it: weekly, by the first run once flake.lock last changed a week ago, or
# when asked for, always through a pull request, since it touches every
# package. The lock's age, not a run's time, decides, as GitHub delays and
# drops scheduled runs; and not nixpkgs' own age, which stays old while its
# channel doesn't move, and would then bump the other inputs in every run.
lock_changed="$(git log -1 --format=%ct -- flake.lock)"
inputs=(nixpkgs nix-darwin home-manager determinate)
if [ "$UPDATE_SYSTEM" = x86_64-linux ] &&
  { { [ -z "$PACKAGES" ] && [ $(($(date -u +%s) - ${lock_changed:-0})) -ge $((7 * 86400)) ]; } ||
    [[ " $PACKAGES " == *" nixpkgs "* ]]; }; then
  # locked INPUT: the root input's locked reference, as JSON. Other inputs'
  # nixpkgs share the root's node names, so go through the root.
  locked() { jq -c --arg i "$1" '.nodes[.nodes.root.inputs[$i]].locked' flake.lock; }
  declare -A before
  for input in "${inputs[@]}"; do before[$input]="$(locked "$input")"; done
  if nix flake update "${inputs[@]}"; then
    if [ -n "$(git status --porcelain -- flake.lock)" ]; then
      # The title names nixpkgs' new revision, or else the inputs that moved.
      if [ "$(locked nixpkgs)" != "${before[nixpkgs]}" ]; then
        rev="$(jq -r '.nodes[.nodes.root.inputs.nixpkgs].locked.rev' flake.lock)"
        title="Update nixpkgs to ${rev:0:12}"
      else
        moved=()
        for input in "${inputs[@]}"; do
          [ "$(locked "$input")" = "${before[$input]}" ] || moved+=("$input")
        done
        # "a", "a and b", "a, b and c".
        title="Update ${moved[0]}"
        for ((i = 1; i < ${#moved[@]}; i++)); do
          if ((i == ${#moved[@]} - 1)); then title+=" and ${moved[i]}"; else title+=", ${moved[i]}"; fi
        done
      fi
      # The body lists each input that moved, with a comparison link for
      # those on GitHub.
      body="Updates the flake's inputs:"$'\n'
      for input in "${inputs[@]}"; do
        [ "$(locked "$input")" != "${before[$input]}" ] || continue
        old_rev="$(jq -r '.rev // empty' <<<"${before[$input]}")"
        new_rev="$(locked "$input" | jq -r '.rev // empty')"
        body+=$'\n'"- \`$input\`: ${old_rev:0:12} → ${new_rev:0:12}"
        case $input in
          nixpkgs) repo=NixOS/nixpkgs ;;
          nix-darwin) repo=nix-darwin/nix-darwin ;;
          home-manager) repo=nix-community/home-manager ;;
          *) repo="" ;;
        esac
        [ -z "$repo" ] || [ -z "$old_rev" ] || [ -z "$new_rev" ] ||
          body+=" (https://github.com/$repo/compare/$old_rev...$new_rev)"
      done
      body+=$'\n\n'"$footer"
      land nixpkgs "$title"
    fi
  else
    echo "::error::nixpkgs: nix flake update failed"
    discard nixpkgs; failed=1
  fi
fi

[ ${#proposals[@]} = 0 ] || ci/drop-approval-runs.sh "${proposals[@]}"
exit "$failed"
