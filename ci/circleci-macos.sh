#!/usr/bin/env bash
# Builds the macOS checks on CircleCI (.circleci/config.yml): `run` starts a
# pipeline for $SHA and waits, failing unless its workflow succeeds; `cancel`
# stops the pipeline `run` started, so that a cancelled Check run spends no
# further credits. Run by check.yml's macos-circleci job. Needs curl and jq.
#
# CIRCLECI_TOKEN       a personal API token (secret)
# CIRCLECI_PROJECT     the project slug, such as circleci/<org id>/<project id>
# CIRCLECI_DEFINITION  the pipeline definition's id (Project Settings →
#                      Pipelines)
# PIPELINE_FILE        where `run` leaves the pipeline's id for `cancel`
set -euo pipefail
: "${CIRCLECI_TOKEN:?is not set}" "${PIPELINE_FILE:?}"
api="${CIRCLECI_API:-https://circleci.com/api/v2}"
interval="${POLL_SECONDS:-15}"

# The token goes in through a file descriptor, not curl's arguments.
request() {
  curl --fail-with-body -sS --retry 5 --retry-connrefused --max-time 60 \
    -H @<(printf 'Circle-Token: %s\n' "$CIRCLECI_TOKEN") "$@"
}

cancel() {
  [ -s "$PIPELINE_FILE" ] || return 0
  local id
  for id in $(request "$api/pipeline/$(cat "$PIPELINE_FILE")/workflow" | jq -r '.items[].id'); do
    request -X POST "$api/workflow/$id/cancel" >/dev/null && echo "Cancelled workflow $id"
  done
}

run() {
  : "${CIRCLECI_PROJECT:?}" "${CIRCLECI_DEFINITION:?}" "${BRANCH:?}" "${SHA:?}" "${CHECKS:?}"
  [[ "$SHA" =~ ^[0-9a-f]{40}$ ]]

  # In parts of at most 512 characters, CircleCI's limit for a value.
  local parts=()
  mapfile -t parts < <(fold -s -w 500 <<<"$CHECKS" | sed 's/ *$//')
  if [ "${#parts[@]}" -gt 4 ]; then
    echo "::error::The checks take ${#parts[@]} parameters, .circleci/config.yml has 4"
    exit 1
  fi
  local body response pipeline
  body="$(jq -n --arg d "$CIRCLECI_DEFINITION" --arg b "$BRANCH" --arg s "$SHA" '
    {definition_id: $d, config: {branch: $b}, checkout: {branch: $b},
     parameters: ({sha: $s} + ($ARGS.positional | to_entries
       | map({key: "checks_\(.key + 1)", value}) | from_entries))}' --args "${parts[@]}")"
  # No retry: a second request would start a second pipeline.
  response="$(request --retry 0 -X POST -H 'Content-Type: application/json' -d "$body" \
    "$api/project/$CIRCLECI_PROJECT/pipeline/run")" ||
    { echo "::error::CircleCI refused the pipeline: $response"; exit 1; }
  pipeline="$(jq -r '.id // empty' <<<"$response")"
  if [ -z "$pipeline" ]; then
    echo "::error::CircleCI started no pipeline: $(jq -r '.message // "no reason given"' <<<"$response")"
    exit 1
  fi
  echo "$pipeline" >"$PIPELINE_FILE"
  echo "Pipeline $(jq -r .number <<<"$response"): https://app.circleci.com/pipelines/$CIRCLECI_PROJECT/$(jq -r .number <<<"$response")"

  # The job's time limit in check.yml ends the wait.
  local last="" failures=0 state="" workflows="" status
  while true; do
    # A new pipeline is not found at first, and one failed request should not
    # lose a running build: only ten in a row end the wait.
    if ! state="$(request "$api/pipeline/$pipeline")" ||
      ! workflows="$(request "$api/pipeline/$pipeline/workflow")"; then
      failures=$((failures + 1))
      if [ "$failures" -ge 10 ]; then
        echo "::error::CircleCI does not tell the pipeline's state: $state $workflows"
        exit 1
      fi
      sleep "$interval"
      continue
    fi
    failures=0
    if [ "$(jq -r .state <<<"$state")" = errored ]; then
      echo "::error::CircleCI: $(jq -r '[.errors[].message] | join("; ")' <<<"$state")"
      exit 1
    fi
    # One workflow, unless it was rerun on CircleCI: the newest counts.
    status="$(jq -r '.items | sort_by(.created_at) | last | .status // "waiting"' <<<"$workflows")"
    [ "$status" = "$last" ] || echo "Workflow: $status"
    last="$status"
    case "$status" in
    success) return 0 ;;
    waiting | running | failing | on_hold) sleep "$interval" ;;
    *)
      echo "::error::The macOS checks ended as $status on CircleCI"
      exit 1
      ;;
    esac
  done
}

case "${1:-}" in
run | cancel) "$1" ;;
*)
  echo "usage: $0 run|cancel" >&2
  exit 2
  ;;
esac
