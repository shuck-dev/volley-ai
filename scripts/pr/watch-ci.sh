#!/usr/bin/env bash
# Wait for every check on a pushed sha of a PR to finish, then report.
# Event-driven: a check suite completing wakes the loop, which re-reads the checks.
# Read-only on GitHub. Exits 1 if any check failed, 8 if WATCH_TIMEOUT ran out.
# Stops on its own, exit 0 with one line and no check summary, once the PR is merged or
# closed, its head is no longer SHA, or it conflicts with its base: "merged:", "closed:",
# "superseded:" or "conflicting:". A mergeable state of UNKNOWN is GitHub still computing, so the wait goes on.

set -euo pipefail

# The sha is required: read straight after a push, the PR head can still be the previous commit.
if [ "$#" -ne 2 ]; then
  echo "usage: watch-ci.sh PR_NUMBER SHA" >&2
  exit 2
fi

pr_number="$1"
sha="$2"
repository="${WATCH_REPO:-shuck-dev/volley}"
total_timeout="${WATCH_TIMEOUT:-3600}"
# An event can land between a read and the listener attaching. The wake-up bound
# makes a lost event cost at most this long, not the whole wait.
wake_seconds="${WATCH_WAKE_SECONDS:-120}"
pr_url="https://github.com/$repository/pull/$pr_number"

read_checks() {
  gh api --paginate "repos/$repository/commits/$sha/check-runs?per_page=100" \
    --jq '.check_runs[] | [.name, .status, (.conclusion // "")] | @tsv'
}

short_sha() {
  echo "${1:0:7}"
}

# Prints "STATE HEAD_SHA MERGEABLE" for the PR, e.g. "OPEN 0123abc... MERGEABLE".
read_pr_state_and_head() {
  gh pr view "$pr_number" -R "$repository" --json state,headRefOid,mergeable \
    --jq '"\(.state) \(.headRefOid) \(.mergeable)"'
}

# A watcher for a stale sha has nothing left to report, so it ends here instead of lingering.
stop_if_stale() {
  local state head mergeable
  read -r state head mergeable <<<"$(read_pr_state_and_head)"
  case "$state" in
    MERGED)
      echo "merged: PR #$pr_number is merged, stopped watching $(short_sha "$sha")"
      exit 0
      ;;
    CLOSED)
      echo "closed: PR #$pr_number is closed, stopped watching $(short_sha "$sha")"
      exit 0
      ;;
  esac
  if [ "$head" != "$sha" ]; then
    echo "superseded: PR #$pr_number head is now $(short_sha "$head"), stopped watching $(short_sha "$sha")"
    exit 0
  fi
  if [ "$mergeable" = "CONFLICTING" ]; then
    echo "conflicting: PR #$pr_number conflicts with its base, stopped watching $(short_sha "$sha")"
    exit 0
  fi
}

deadline=$((SECONDS + total_timeout))

while :; do
  stop_if_stale
  checks="$(read_checks)"
  pending="$(awk -F'\t' '$2 != "completed"' <<<"$checks" | wc -l)"
  total="$(grep -c . <<<"$checks" || true)"
  # Zero runs means they have not been created yet (just pushed): wait for one.
  if [ "$total" -gt 0 ] && [ "$pending" -eq 0 ]; then
    break
  fi
  remaining=$((deadline - SECONDS))
  if [ "$remaining" -le 0 ]; then
    echo "timed out after ${total_timeout}s with $pending of $total checks pending" >&2
    exit 8
  fi
  wait_seconds=$((remaining < wake_seconds ? remaining : wake_seconds))
  rc=0
  gh event listen --resource "$pr_url" \
    --event com.github.pull_request.check_suite.status.changed.v1 \
    --timeout "${wait_seconds}s" >/dev/null || rc=$?
  if [ "$rc" -ne 0 ] && [ "$rc" -ne 8 ]; then
    echo "gh event listen failed with exit $rc" >&2
    exit "$rc"
  fi
done

failed=0
while IFS=$'\t' read -r name _ conclusion; do
  echo "$name=$conclusion"
  case "$conclusion" in
    success | neutral | skipped) ;;
    *) failed=1 ;;
  esac
done <<<"$checks"

echo "sha=$sha"
echo "mergeable=$(gh pr view "$pr_number" -R "$repository" --json mergeable,mergeStateStatus \
  --jq '"\(.mergeable) (\(.mergeStateStatus))"')"

exit "$failed"
