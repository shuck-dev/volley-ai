#!/usr/bin/env bash
# Wait until a PR is merged or closed, or the merge queue removes it unmerged.
# On merge it fast-forwards a clean main tree and deletes the branch's layout captures and worktree.
# It deletes the local head branch only when its tip is the merged commit and no worktree holds it.
# It then prints the linked Linear issue's state.
# It is read-only on GitHub, never deletes main and never removes a dirty worktree.
# It never deletes anything outside build/layout-capture/<branch>.
# Prints "merged:", "closed:", "conflicting:", "watch failed:", or "dequeued:" with reason and time.
# A PR that merged or closed after a removal prints "dequeued:" first and exits as merged or closed.
# Exits 0 merged, 1 closed or dequeued, 2 bad input, 3 watch failed, 5 conflicting, 8 timed out.
# WATCH_SINCE is UTC, so a BST time with a Z added is an hour late and hides that hour's kicks.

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
# No state event covers a queue removal or a new conflict, and a queue run lasts about a minute.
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
          state headRefName headRefOid mergeable
          timelineItems(last: 10, itemTypes: [REMOVED_FROM_MERGE_QUEUE_EVENT]) {
            nodes { ... on RemovedFromMergeQueueEvent { createdAt reason } }
          }
        }
      }
    }' --jq '.data.repository.pullRequest
      | ([.timelineItems.nodes[] | select(.reason != "merged")] | last) as $removal
      | [.state, .headRefName, .headRefOid, .mergeable,$removal.createdAt, $removal.reason] | @tsv'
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

delete_merged_branch() {
  local head_branch="$1" merged_commit="$2" tip checkout_path

  if [ "$head_branch" = "main" ]; then
    echo "branch: 'main' is never deleted"
  elif ! tip="$(git -C "$main_tree" rev-parse --verify --quiet "refs/heads/$head_branch")"; then
    echo "branch: none for '$head_branch'"
  elif [ "$tip" != "$merged_commit" ]; then
    echo "branch: '$head_branch' differs from the merged commit, left alone"
  else
    checkout_path="$(git -C "$main_tree" for-each-ref --format='%(worktreepath)' "refs/heads/$head_branch")"

    # A squash merge leaves the branch unmerged in git's eyes, so only -D deletes it.
    if [ -n "$checkout_path" ]; then
      echo "branch: '$head_branch' is checked out at $checkout_path, left alone"
    elif git -C "$main_tree" branch -D "$head_branch" >/dev/null; then
      echo "branch: deleted $head_branch"
    else
      echo "branch: deleting $head_branch failed, left alone"
    fi
  fi
}

# Runs a command, waiting out each delay in turn after a failure, and once more after the last.
retry() {
  local label="$1" delays="$2" delay
  shift 2

  for delay in $delays; do
    if "$@"; then
      return 0
    fi

    echo "$label: failed, retrying in ${delay}s" >&2
    sleep "$delay"
  done

  "$@"
}

# Prints the state line only when every field the loop needs is there.
read_complete_state() {
  local line complete=$'^(OPEN|CLOSED|MERGED)\t[^\t]+\t[^\t]+\t(MERGEABLE|CONFLICTING|UNKNOWN)\t'
  line="$(read_state)" || return 1
  [[ "$line" =~ $complete ]] || return 1
  printf '%s\n' "$line"
}

# The listener only cuts a wait short, so when it fails the rest of the wait is slept out.
wait_for_event() {
  local started_at=$SECONDS exit_code=0 unwaited_seconds
  gh event listen --resource "$pr_url" \
    --event com.github.pull_request.state.changed.v1 \
    --timeout "$1s" >/dev/null || exit_code=$?

  # Exit 8 is the listener reaching its timeout.
  if [ "$exit_code" -eq 0 ] || [ "$exit_code" -eq 8 ]; then
    return 0
  fi
  echo "listen: failed with exit $exit_code" >&2
  unwaited_seconds=$(($1 - (SECONDS - started_at)))

  if [ "$unwaited_seconds" -gt 0 ]; then
    sleep "$unwaited_seconds"
  fi
}

give_up() {
  # A watch with no removal to start from resumes from its own start time.
  local since="${removed_at_start:-$watch_started_at}"
  echo "watch failed: could not read PR #$pr_number, no longer watching, restart with WATCH_SINCE=$since"

  exit 3
}

on_merged() {
  local head_branch="$1" merged_commit="$2"
  echo "merged: PR #$pr_number"
  local current_branch
  current_branch="$(git -C "$main_tree" branch --show-current)"

  # Another fetch, such as a second watcher's, can hold the ref lock for a moment.
  if ! retry fetch "1 2 3 4" git -C "$main_tree" fetch origin; then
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
  delete_merged_branch "$head_branch" "$merged_commit"

  linear_state
}

deadline=$((SECONDS + total_timeout))
watch_started_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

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
  # The delays add up to over three minutes, to ride out a short network drop.
  state_line="$(retry read "5 10 20 40 60 60" read_complete_state)" || give_up
  IFS=$'\t' read -r state head_branch head_commit mergeable removed_at removal_reason <<<"$state_line"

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
      on_merged "$head_branch" "$head_commit"

      exit 0
      ;;
    CLOSED)
      echo "closed: PR #$pr_number closed without merging"

      exit 1
      ;;
  esac

  if [ "$mergeable" = "CONFLICTING" ]; then
    echo "conflicting: PR #$pr_number conflicts with its base, stopped watching"

    exit 5
  fi

  remaining=$((deadline - SECONDS))

  if [ "$remaining" -le 0 ]; then
    echo "timed out after ${total_timeout}s, PR #$pr_number still open" >&2

    exit 8
  fi
  wait_seconds=$((remaining < wake_seconds ? remaining : wake_seconds))
  wait_for_event "$wait_seconds"
done
