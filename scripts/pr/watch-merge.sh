#!/usr/bin/env bash
# Wait until a PR is merged or closed, or the merge queue removes it unmerged.
# On merge it fetches, fast-forwards a clean main tree and deletes the merged branch's layout captures (build/layout-capture/<branch>).
# It then removes the PR's worktree and prints the linked Linear issue's state.
# It is read-only on GitHub, never forces, never deletes a branch and never runs git in a dirty tree.
# It never deletes anything outside build/layout-capture/<branch>.
# It also stops with exit 0 when the PR turns CONFLICTING with its base ("conflicting:").
# A push to main raises no state event on the PR, so the periodic re-read below is what notices it.
# A removal from the merge queue since the watch started prints "dequeued:" with its reason and time.
# The PR's timeline records it, so a removal between two reads is still seen.
# A PR that merged after such a removal prints both lines and counts as merged.
# Exits 0 on merged or conflicting, 1 on closed or dequeued unmerged, 3 if it cannot keep watching, 8 if WATCH_TIMEOUT ran out.

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: watch-merge.sh PR_NUMBER" >&2

  exit 2
fi

pr_number="$1"
repository="${WATCH_REPO:-shuck-dev/volley}"
main_tree="${WATCH_MAIN_TREE:-/home/josh/gamedev/volley}"
total_timeout="${WATCH_TIMEOUT:-86400}"
# shellcheck source=worktree-helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/worktree-helpers.sh"
# No event covers a PR leaving the merge queue, and a queue run lasts about a minute.
# The wait therefore wakes to re-read, while merge and close still arrive as events.
wake_seconds="${WATCH_WAKE_SECONDS:-60}"
pr_url="https://github.com/$repository/pull/$pr_number"
owner="${repository%%/*}"
name="${repository##*/}"

# A successful merge also records a removal, with reason "merged", which can precede the merge itself.
read_state() {
  # shellcheck disable=SC2016 # GraphQL variables, not shell
  gh api graphql -f owner="$owner" -f name="$name" -F number="$pr_number" -f query='
    query($owner: String!, $name: String!, $number: Int!) {
      repository(owner: $owner, name: $name) {
        pullRequest(number: $number) {
          state headRefName mergeable
          timelineItems(last: 10, itemTypes: [REMOVED_FROM_MERGE_QUEUE_EVENT]) {
            nodes { ... on RemovedFromMergeQueueEvent { createdAt reason } }
          }
        }
      }
    }' --jq '.data.repository.pullRequest
      | ([.timelineItems.nodes[] | select(.reason != "merged")] | last) as $removal
      | [.state, .headRefName, .mergeable, $removal.createdAt, $removal.reason] | @tsv'
}

linear_state() {
  [ -n "${LINEAR_API_KEY:-}" ] || return 0
  local body response
  body="$(jq -n --arg url "$pr_url" '{
    query: "query($url: String!) { attachmentsForURL(url: $url) { nodes { issue { identifier state { name } } } } }",
    variables: {url: $url}
  }')"
  response="$(curl -fsS https://api.linear.app/graphql \
    -H "Authorization: $LINEAR_API_KEY" -H "Content-Type: application/json" \
    --data "$body")" || return 0
  jq -r '.data.attachmentsForURL.nodes[]?.issue | select(. != null) | "linear: \(.identifier) is \(.state.name)"' \
    <<<"$response"
}

# Deletes <tree>/build/layout-capture/<branch>, the folder capture.sh writes a PR's captures to.
# The folder's resolved path must be exactly the capture root plus the branch name.
# That keeps `..`, `.`, empty segments and symlinks from reaching outside it.
# Empty parent folders, such as feature/ of feature/1419-x, go too.
remove_captures() {
  local tree="$1" head_branch="$2"
  local capture_root="$tree/build/layout-capture"

  case "$head_branch" in
    "" | /* | */ | *//* | . | .. | ./* | ../* | */. | */.. | */./* | */../*)
      echo "captures: refused branch name '$head_branch' in $tree"

      return 0
      ;;
  esac

  if [ ! -d "$capture_root/$head_branch" ]; then
    echo "captures: none for '$head_branch' in $tree"

    return 0
  fi
  local expected_root real_root real_folder
  expected_root="$(realpath -e "$tree")/build/layout-capture"
  real_root="$(realpath -e "$capture_root")"
  real_folder="$(realpath -e "$capture_root/$head_branch")"

  if [ "$real_root" != "$expected_root" ] || [ "$real_folder" != "$real_root/$head_branch" ]; then
    echo "captures: refused $capture_root/$head_branch, it resolves to $real_folder"

    return 0
  fi
  rm -rf -- "$real_folder"
  echo "captures: removed $real_folder"
  local parent="${real_folder%/*}"

  while [ "$parent" != "$real_root" ] && rmdir -- "$parent" 2>/dev/null; do
    parent="${parent%/*}"
  done
}

# Runs a command up to five times, waiting a second longer after each failure.
retry() {
  local label="$1" attempt
  shift

  for attempt in 1 2 3 4 5; do
    if "$@"; then
      return 0
    fi

    echo "$label: attempt $attempt failed, retrying" >&2
    sleep "$attempt"
  done

  return 1
}

# Prints the state line only when every field the loop needs is there.
read_complete_state() {
  local line complete=$'^(OPEN|CLOSED|MERGED)\t[^\t]+\t(MERGEABLE|CONFLICTING|UNKNOWN)\t'
  line="$(read_state)" || return 1
  [[ "$line" =~ $complete ]] || return 1
  printf '%s\n' "$line"
}

wait_for_event() {
  local exit_code=0
  gh event listen --resource "$pr_url" \
    --event com.github.pull_request.state.changed.v1 \
    --timeout "$1s" >/dev/null || exit_code=$?

  # Exit 8 is the listener reaching its timeout.
  [ "$exit_code" -eq 0 ] || [ "$exit_code" -eq 8 ]
}

give_up() {
  echo "watch failed: could not $1 PR #$pr_number, no longer watching"

  exit 3
}

on_merged() {
  local head_branch="$1"
  echo "merged: PR #$pr_number"
  local current_branch
  current_branch="$(git -C "$main_tree" branch --show-current)"

  # Another fetch, such as a second watcher's, can hold the ref lock for a moment.
  if ! retry fetch git -C "$main_tree" fetch origin; then
    echo "main tree: fetch failed, left alone"
  elif [ "$current_branch" != "main" ]; then
    echo "main tree: on '$current_branch', left alone"
  elif [ -n "$(git -C "$main_tree" status --porcelain)" ]; then
    echo "main tree: dirty, left alone"
  elif git -C "$main_tree" merge --ff-only origin/main; then
    echo "main tree: fast-forwarded to $(git -C "$main_tree" rev-parse --short HEAD)"
  else
    echo "main tree: fast-forward failed, left alone"
  fi
  remove_captures "$main_tree" "$head_branch"

  local worktree_path
  worktree_path="$(find_worktree "$head_branch")"

  if [ -n "$worktree_path" ]; then
    remove_captures "$worktree_path" "$head_branch"
  fi

  if [ -z "$worktree_path" ]; then
    echo "worktree: none for '$head_branch'"
  elif ! restore_import_files "$worktree_path"; then
    echo "worktree: $worktree_path is dirty, left alone"
  # Two --force flags because the harness locks its worktrees and git refuses to remove a locked one without both.
  # Dirtiness was checked above, so force only lifts the lock.
  elif git -C "$main_tree" worktree remove --force --force "$worktree_path"; then
    echo "worktree: removed $worktree_path"
  else
    echo "worktree: removing $worktree_path failed, left alone"
  fi

  linear_state
}

deadline=$((SECONDS + total_timeout))

# A restart passes WATCH_SINCE, such as 2026-12-23T11:00:00Z, to report removals made after it.
if [ -n "${WATCH_SINCE:-}" ]; then
  # Times are compared as text, so only GitHub's own format orders correctly.
  if [[ ! "$WATCH_SINCE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]]; then
    echo "WATCH_SINCE must look like 2026-12-23T11:00:00Z, got '$WATCH_SINCE'" >&2

    exit 2
  fi
  removed_at_start="$WATCH_SINCE"
fi

while :; do
  state_line="$(retry read read_complete_state)" || give_up "read"
  IFS=$'\t' read -r state head_branch mergeable removed_at removal_reason <<<"$state_line"

  # Without WATCH_SINCE the first read sets this, so a removal older than the watch is not reported.
  if [ -z "${removed_at_start+set}" ]; then
    removed_at_start="$removed_at"
  fi

  if [[ "$removed_at" > "$removed_at_start" ]]; then
    echo "dequeued: PR #$pr_number left the merge queue at $removed_at (${removal_reason:-no reason given})"

    if [ "$state" = "OPEN" ]; then
      exit 1
    fi
  fi

  case "$state" in
    MERGED)
      on_merged "$head_branch"

      exit 0
      ;;
    CLOSED)
      echo "closed: PR #$pr_number closed without merging"

      exit 1
      ;;
  esac

  if [ "$mergeable" = "CONFLICTING" ]; then
    echo "conflicting: PR #$pr_number conflicts with its base, stopped watching"

    exit 0
  fi

  remaining=$((deadline - SECONDS))

  if [ "$remaining" -le 0 ]; then
    echo "timed out after ${total_timeout}s, PR #$pr_number still open" >&2

    exit 8
  fi
  wait_seconds=$((remaining < wake_seconds ? remaining : wake_seconds))
  retry listen wait_for_event "$wait_seconds" || give_up "listen for events on"
done
