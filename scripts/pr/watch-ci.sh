#!/usr/bin/env bash
# Wait for every check on a pushed sha of a PR to finish, then report.
# Event-driven: a check suite completing wakes the loop, which re-reads the checks.
# Each check is judged by its latest run, so a run superseded by a newer one of the same name is ignored.
# Read-only on GitHub. Exits 1 if any check failed, 5 on a conflict, 8 if WATCH_TIMEOUT ran out.
# It also stops on its own with one line, "merged:", "closed:", "superseded:" or "conflicting:".
# That happens once the PR is merged or closed, its head is no longer SHA, or it conflicts with its base.
# The first three exit 0, as nothing is left to watch.
# A mergeable state of UNKNOWN is GitHub still computing, so the wait goes on.
# A PR head that is an ancestor of SHA is GitHub not yet caught up to the push, so the wait goes on.
# "superseded:" is only for a head that moved past SHA or away from it.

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
# An event can land between a read and the listener attaching.
# The wake-up bound makes a lost event cost at most this long, not the whole wait.
wake_seconds="${WATCH_WAKE_SECONDS:-120}"
# While the PR head lags the pushed sha no event is coming, so poll on this short interval instead.
lag_poll_seconds="${WATCH_LAG_POLL_SECONDS:-5}"
pr_url="https://github.com/$repository/pull/$pr_number"

# One tab-separated "name, status, conclusion" line per check name, from its latest run (highest run id).
# The name alone is the key, so two workflows sharing a job name would hide each other.
# That cannot happen while every job name in volley's workflows is unique, so keep them unique.
# A body edit re-fires the workflows and cancels the earlier runs, which stay listed beside the new ones.
read_checks() {
  gh api --paginate "repos/$repository/commits/$sha/check-runs?per_page=100" \
    --jq '.check_runs[] | [.id, .name, .status, (.conclusion // "")] | @tsv' |
    LC_ALL=C sort -t$'\t' -k2,2 -k1,1nr |
    awk -F'\t' '!seen[$2]++ { print $2 "\t" $3 "\t" $4 }'
}

short_sha() {
  echo "${1:0:7}"
}

# Prints "STATE HEAD_SHA MERGEABLE" for the PR, e.g. "OPEN 0123abc... MERGEABLE".
read_pr_state_and_head() {
  gh pr view "$pr_number" -R "$repository" --json state,headRefOid,mergeable \
    --jq '"\(.state) \(.headRefOid) \(.mergeable)"'
}

# Reports how the PR head relates to SHA as GitHub names it for the compare HEAD...SHA.
# That is identical, ahead, behind or diverged, and "ahead" means HEAD is an ancestor of SHA.
head_to_sha_status() {
  gh api "repos/$repository/compare/$1...$sha" --jq '.status'
}

# Sets head_lagging to 1 while the PR head is an ancestor of SHA (the push has not reached the PR yet).
head_lagging=0

stop_conflicting() {
  echo "conflicting: PR #$pr_number conflicts with its base, stopped watching $(short_sha "$sha")"

  exit 5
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
  head_lagging=0

  if [ "$head" != "$sha" ]; then
    local relation
    relation="$(head_to_sha_status "$head")"

    case "$relation" in
      ahead)
        head_lagging=1

        return 0
        ;;
      identical) ;;
      *)
        echo "superseded: PR #$pr_number head is now $(short_sha "$head"), stopped watching $(short_sha "$sha")"

        exit 0
        ;;
    esac
  fi

  if [ "$mergeable" = "CONFLICTING" ]; then
    stop_conflicting
  fi
}

deadline=$((SECONDS + total_timeout))

while :; do
  stop_if_stale

  if [ "$head_lagging" -eq 1 ]; then
    if [ $((deadline - SECONDS)) -le 0 ]; then
      echo "timed out after ${total_timeout}s waiting for PR #$pr_number to move to $(short_sha "$sha")" >&2

      exit 8
    fi
    sleep "$lag_poll_seconds"
    continue
  fi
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
mergeable="$(gh pr view "$pr_number" -R "$repository" --json mergeable,mergeStateStatus \
  --jq '"\(.mergeable) (\(.mergeStateStatus))"')" || mergeable=UNKNOWN
echo "mergeable=$mergeable"

# A conflict can appear while the last checks finish, and a failed check keeps its own exit code.
if [ "$failed" -eq 0 ] && [[ "$mergeable" == CONFLICTING* ]]; then
  stop_conflicting
fi

exit "$failed"
