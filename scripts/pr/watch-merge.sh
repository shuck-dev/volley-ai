#!/usr/bin/env bash
# Wait until a PR is merged or closed, or leaves the merge queue unmerged.
# On merge: fetch, fast-forward a clean main tree, remove the PR's worktree, and
# print the linked Linear issue's state. Read-only on GitHub; never forces,
# never deletes a branch, never runs git in a dirty tree.
# Exits 0 on merged, 1 on closed or dequeued unmerged, 8 if WATCH_TIMEOUT ran out.

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: watch-merge.sh PR_NUMBER" >&2
  exit 2
fi

pr_number="$1"
repository="${WATCH_REPO:-shuck-dev/volley}"
main_tree="${WATCH_MAIN_TREE:-/home/josh/gamedev/volley}"
worktree_root="${WATCH_WORKTREE_ROOT:-/home/josh/gamedev/volley-worktrees}"
total_timeout="${WATCH_TIMEOUT:-86400}"
# No event covers a PR leaving the merge queue, so the wait wakes now and then to
# re-read the queue flag. Merge and close still arrive as events.
wake_seconds="${WATCH_WAKE_SECONDS:-600}"
pr_url="https://github.com/$repository/pull/$pr_number"
owner="${repository%%/*}"
name="${repository##*/}"

read_state() {
  # shellcheck disable=SC2016 # GraphQL variables, not shell
  gh api graphql -f owner="$owner" -f name="$name" -F number="$pr_number" -f query='
    query($owner: String!, $name: String!, $number: Int!) {
      repository(owner: $owner, name: $name) {
        pullRequest(number: $number) { state isInMergeQueue headRefName }
      }
    }' --jq '.data.repository.pullRequest | [.state, .isInMergeQueue, .headRefName] | @tsv'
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

on_merged() {
  local head_branch="$1"
  echo "merged: PR #$pr_number"
  git -C "$main_tree" fetch origin
  local current_branch
  current_branch="$(git -C "$main_tree" branch --show-current)"
  if [ "$current_branch" != "main" ]; then
    echo "main tree: on '$current_branch', left alone"
  elif [ -n "$(git -C "$main_tree" status --porcelain)" ]; then
    echo "main tree: dirty, left alone"
  else
    git -C "$main_tree" merge --ff-only origin/main
    echo "main tree: fast-forwarded to $(git -C "$main_tree" rev-parse --short HEAD)"
  fi

  local worktree_path="" line
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) candidate="${line#worktree }" ;;
      "branch refs/heads/$head_branch")
        case "$candidate" in "$worktree_root"/*) worktree_path="$candidate" ;; esac
        ;;
    esac
  done < <(git -C "$main_tree" worktree list --porcelain)
  if [ -z "$worktree_path" ]; then
    echo "worktree: none for '$head_branch'"
  elif [ -n "$(git -C "$worktree_path" status --porcelain)" ]; then
    echo "worktree: $worktree_path is dirty, left alone"
  else
    git -C "$main_tree" worktree remove "$worktree_path"
    echo "worktree: removed $worktree_path"
  fi

  linear_state
}

deadline=$((SECONDS + total_timeout))
was_queued=0

while :; do
  IFS=$'\t' read -r state queued head_branch < <(read_state)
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
