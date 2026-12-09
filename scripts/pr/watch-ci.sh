#!/usr/bin/env bash
# Wait for every check on a PR's head (or a given sha) to finish, then report.
# Event-driven: a check suite completing wakes the loop, which re-reads the checks.
# Read-only on GitHub. Exits 1 if any check failed, 8 if WATCH_TIMEOUT ran out.

set -euo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "usage: watch-ci.sh PR_NUMBER [SHA]" >&2
  exit 2
fi

pr_number="$1"
repository="${WATCH_REPO:-shuck-dev/volley}"
total_timeout="${WATCH_TIMEOUT:-3600}"
# An event can land between a read and the listener attaching. The wake-up bound
# makes a lost event cost at most this long, not the whole wait.
wake_seconds="${WATCH_WAKE_SECONDS:-120}"
pr_url="https://github.com/$repository/pull/$pr_number"

head_sha="$(gh pr view "$pr_number" -R "$repository" --json headRefOid --jq .headRefOid)"
sha="${2:-$head_sha}"

read_checks() {
  gh api --paginate "repos/$repository/commits/$sha/check-runs?per_page=100" \
    --jq '.check_runs[] | [.name, .status, (.conclusion // "")] | @tsv'
}

deadline=$((SECONDS + total_timeout))

while :; do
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
    --event com.github.pull_request.check_suite.status.changed.v1,com.github.pull_request.head.changed.v1 \
    --timeout "${wait_seconds}s" >/dev/null || rc=$?
  if [ "$rc" -ne 0 ] && [ "$rc" -ne 8 ]; then
    echo "gh event listen failed with exit $rc" >&2
    exit "$rc"
  fi
  # A push moves the head: follow it unless the caller pinned a sha.
  if [ -z "${2:-}" ]; then
    sha="$(gh pr view "$pr_number" -R "$repository" --json headRefOid --jq .headRefOid)"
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
