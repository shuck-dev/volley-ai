#!/usr/bin/env bash
# Wait until a PR is merged or closed, or leaves the merge queue unmerged.
# On merge it fetches, fast-forwards a clean main tree and deletes the merged branch's layout captures (build/layout-capture/<branch>).
# It then removes the PR's worktree and prints the linked Linear issue's state.
# It is read-only on GitHub, never forces, never deletes a branch and never runs git in a dirty tree.
# It never deletes anything outside build/layout-capture/<branch>.
# It also stops with exit 0 when the PR turns CONFLICTING with its base ("conflicting:").
# A push to main raises no event on the PR, so the periodic re-read below is what notices it.
# Exits 0 on merged or conflicting, 1 on closed or dequeued unmerged, 8 if WATCH_TIMEOUT ran out.

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: watch-merge.sh PR_NUMBER" >&2

  exit 2
fi

pr_number="$1"
repository="${WATCH_REPO:-shuck-dev/volley}"
main_tree="${WATCH_MAIN_TREE:-/home/josh/gamedev/volley}"
total_timeout="${WATCH_TIMEOUT:-86400}"
# No event covers a PR leaving the merge queue or turning conflicting, so the wait wakes now and then to re-read both.
# Merge and close still arrive as events.
wake_seconds="${WATCH_WAKE_SECONDS:-600}"
pr_url="https://github.com/$repository/pull/$pr_number"
owner="${repository%%/*}"
name="${repository##*/}"

read_state() {
  # shellcheck disable=SC2016 # GraphQL variables, not shell
  gh api graphql -f owner="$owner" -f name="$name" -F number="$pr_number" -f query='
    query($owner: String!, $name: String!, $number: Int!) {
      repository(owner: $owner, name: $name) {
        pullRequest(number: $number) { state isInMergeQueue headRefName mergeable }
      }
    }' --jq '.data.repository.pullRequest | [.state, .isInMergeQueue, .headRefName, .mergeable] | @tsv'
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

# Prints the path of the worktree that has <branch> checked out, wherever it lives.
# That covers the old worktree root and the main tree's .claude/worktrees, and the main tree never matches as the first entry.
find_worktree() {
  local head_branch="$1" line candidate="" first=1 found=""

  while IFS= read -r line; do
    case "$line" in
      "worktree "*)
        candidate="${line#worktree }"

        if [ "$first" -eq 1 ]; then candidate=""; first=0; fi
        ;;
      "branch refs/heads/$head_branch")
        if [ -n "$candidate" ]; then found="$candidate"; fi
        ;;
    esac
  done < <(git -C "$main_tree" worktree list --porcelain)
  printf '%s' "$found"
}

# A headless Godot import rewrites tracked .import files and nothing else.
# Restore those, then succeed only if the worktree has no other change.
restore_import_files() {
  local tree="$1" status_line
  local -a import_files=()

  while IFS= read -r status_line; do
    case "$status_line" in
      "M  "*.import | " M "*.import | "MM "*.import) import_files+=("${status_line:3}") ;;
    esac
  done < <(git -C "$tree" status --porcelain)

  if [ "${#import_files[@]}" -gt 0 ]; then
    git -C "$tree" checkout HEAD -- "${import_files[@]}"
  fi
  [ -z "$(git -C "$tree" status --porcelain)" ]
}

# Another fetch in the same repository, such as a second watcher or an editor, holds the ref lock for a moment.
# A failed fetch is therefore retried before the fast-forward is skipped.
fetch_origin() {
  local attempt

  for attempt in 1 2 3 4 5; do
    if git -C "$main_tree" fetch origin; then
      return 0
    fi

    echo "fetch: attempt $attempt failed, retrying" >&2
    sleep "$attempt"
  done

  return 1
}

on_merged() {
  local head_branch="$1"
  echo "merged: PR #$pr_number"
  local current_branch
  current_branch="$(git -C "$main_tree" branch --show-current)"

  if ! fetch_origin; then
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
was_queued=0

while :; do
  IFS=$'\t' read -r state queued head_branch mergeable < <(read_state)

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

  if [ "$queued" = "true" ]; then
    was_queued=1
  elif [ "$was_queued" -eq 1 ]; then
    echo "dequeued: PR #$pr_number left the merge queue unmerged"

    exit 1
  fi
  remaining=$((deadline - SECONDS))

  if [ "$remaining" -le 0 ]; then
    echo "timed out after ${total_timeout}s, PR #$pr_number still open" >&2

    exit 8
  fi
  wait_seconds=$((remaining < wake_seconds ? remaining : wake_seconds))
  rc=0
  gh event listen --resource "$pr_url" \
    --event com.github.pull_request.state.changed.v1 \
    --timeout "${wait_seconds}s" >/dev/null || rc=$?

  if [ "$rc" -ne 0 ] && [ "$rc" -ne 8 ]; then
    echo "gh event listen failed with exit $rc" >&2

    exit "$rc"
  fi
done
