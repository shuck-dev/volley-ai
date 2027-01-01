#!/usr/bin/env bash
# watch-merge reads queue removals from the PR's timeline, so one between two reads is still reported.
# A stub gh serves one fixture per read and a throwaway repository stands in for the main tree.
set -uo pipefail

# A commit hook exports GIT_DIR and friends, which would point the script's git calls at this repository.
# shellcheck disable=SC2046 # one variable name per word
unset $(git rev-parse --local-env-vars) LINEAR_API_KEY WATCH_REPO WATCH_SINCE WATCH_WAKE_SECONDS

script="$(cd "$(dirname "$0")/.." && pwd)/watch-merge.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
passed=0
failed=0

git init -q -b main "$work/origin"
git -C "$work/origin" -c user.name=test -c user.email=test@example.invalid commit -q --allow-empty -m start
git clone -q "$work/origin" "$work/main"
head_sha="$(git -C "$work/main" rev-parse --short HEAD)"
merged_commit="$(git -C "$work/main" rev-parse HEAD)"

# The last fixture repeats once the reads run past it.
cat >"$work/gh" <<'STUB'
#!/usr/bin/env bash
if [ "$1 $2" = "api graphql" ]; then
  read_number=$(($(cat "$READS/count") + 1))
  echo "$read_number" >"$READS/count"
  fixture="$READS/$read_number.json"
  [ -f "$fixture" ] || fixture="$(printf '%s\n' "$READS"/[0-9]*.json | sort -V | tail -n 1)"
  jq -r "${*: -1}" "$fixture"
else
  listen_number=$(($(cat "$READS/listens" 2>/dev/null || echo 0) + 1))
  echo "$listen_number" >"$READS/listens"
  [ ! -f "$READS/listen-seconds" ] || command -p sleep "$(cat "$READS/listen-seconds")"
  [ "$listen_number" -gt "$(cat "$READS/listen-failures" 2>/dev/null || echo 0)" ] || exit 1
  echo "${*: -1}" >>"$READS/timeouts"
  exit 8
fi
STUB

# Records each back-off instead of waiting it out.
cat >"$work/sleep" <<'STUB'
#!/usr/bin/env bash
echo "$1" >>"$READS/sleeps"
STUB
# Fixes the time a watch starts.
cat >"$work/date" <<'STUB'
#!/usr/bin/env bash
echo 2026-12-23T10:00:00Z
STUB
chmod +x "$work/gh" "$work/sleep" "$work/date"

# Writes one read's response: case name, read number, state, mergeable, then removals as time=reason.
respond() {
  local folder="$work/$1" number="$2" state="$3" mergeable="$4" nodes
  shift 4
  mkdir -p "$folder"
  nodes="$(printf '%s\n' "$@" | jq -R 'select(. != "") | split("=") | {createdAt: .[0], reason: .[1]}' | jq -s .)"
  jq -n --arg state "$state" --arg mergeable "$mergeable" --argjson nodes "$nodes" \
    --arg branch "${HEAD_BRANCH:-feature/1-x}" --arg commit "$merged_commit" \
    '{data: {repository: {pullRequest: {state: $state, headRefName: $branch, headRefOid: $commit,
      mergeable: $mergeable, timelineItems: {nodes: $nodes}}}}}' >"$folder/$number.json"
}

check() {
  local label="$1" folder="$work/$2" expected_exit_code="$3" expected_output="$4" output exit_code
  echo 0 >"$folder/count"
  output="$(READS="$folder" PATH="$work:$PATH" WATCH_MAIN_TREE="$work/main" WATCH_TIMEOUT="${WATCH_TIMEOUT:-5}" \
    "$script" 1765 2>/dev/null)"
  exit_code=$?

  if [ "$exit_code" = "$expected_exit_code" ] && [ "$output" = "$expected_output" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): exit_code=$exit_code"
    echo "$output"
  fi
}

merged="merged: PR #1765
Already up to date.
main tree: fast-forwarded to $head_sha
captures: none for 'feature/1-x' in $work/main
worktree: none for 'feature/1-x'
branch: none for 'feature/1-x'"
old="2026-12-23T11:21:22Z=failed_checks"
new="2026-12-23T11:58:39Z=failed_checks"
at_merge="2026-12-23T12:30:00Z=merged"
kicked="dequeued: PR #1765 left the merge queue at 2026-12-23T11:58:39Z (failed_checks)"

respond between-reads 1 OPEN MERGEABLE
respond between-reads 2 OPEN MERGEABLE "$new"
check "watch-merge reports removal when it falls between two reads" between-reads 1 "$kicked"

respond after-an-old-one 1 OPEN MERGEABLE "$old"
respond after-an-old-one 2 OPEN MERGEABLE "$old" "$new"
check "watch-merge reports new removal when old removal precedes it" after-an-old-one 1 "$kicked"

respond old-at-start 1 OPEN MERGEABLE "$old"
respond old-at-start 2 OPEN MERGEABLE "$old"
respond old-at-start 3 MERGED UNKNOWN "$old" "$at_merge"
check "watch-merge skips old removal when it predates watch" old-at-start 0 "$merged"

respond kick-then-merge 1 OPEN MERGEABLE
respond kick-then-merge 2 MERGED UNKNOWN "$new" "$at_merge"
check "watch-merge reports removal and merge when merge follows removal" kick-then-merge 0 "$kicked
$merged"

respond ordinary-merge 1 OPEN MERGEABLE
respond ordinary-merge 2 MERGED UNKNOWN "$at_merge"
check "watch-merge reports merge when PR merges" ordinary-merge 0 "$merged"

# The removal for a merge can be read while the PR still shows as open.
respond removal-before-merge 1 OPEN MERGEABLE
respond removal-before-merge 2 OPEN MERGEABLE "$at_merge"
respond removal-before-merge 3 MERGED UNKNOWN "$at_merge"
check "watch-merge reports merge only when merge removal is read while PR is open" removal-before-merge 0 "$merged"

respond kick-then-close 1 OPEN MERGEABLE
respond kick-then-close 2 CLOSED UNKNOWN "$new"
check "watch-merge reports removal and close when PR closes after removal" kick-then-close 1 "$kicked
closed: PR #1765 closed without merging"

respond kick-for-conflict 1 OPEN MERGEABLE
respond kick-for-conflict 2 OPEN CONFLICTING "2026-12-23T11:58:39Z=merge_conflict"
check "watch-merge reports removal when PR conflicts in queue" kick-for-conflict 1 "dequeued: PR #1765 left the merge queue at 2026-12-23T11:58:39Z (merge_conflict)"

respond manual-removal 1 OPEN MERGEABLE
respond manual-removal 2 OPEN MERGEABLE "2026-12-23T11:58:39Z=manual"
check "watch-merge reports removal when it is manual" manual-removal 1 "dequeued: PR #1765 left the merge queue at 2026-12-23T11:58:39Z (manual)"

respond conflicting 1 OPEN CONFLICTING "$old"
check "watch-merge exits 5 when PR conflicts outside queue" conflicting 5 "conflicting: PR #1765 conflicts with its base, stopped watching"

respond default-wake 1 OPEN MERGEABLE
respond default-wake 2 MERGED UNKNOWN
WATCH_TIMEOUT=600 check "watch-merge reports merge when wake time is default" default-wake 0 "$merged"

if [ "$(cat "$work/default-wake/timeouts")" = "60s" ]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (watch-merge listens for 60s when wake time is default): $(cat "$work/default-wake/timeouts")"
fi

# Records what a case's stubs saw, as one space-separated line.
check_log() {
  local label="$1" folder="$work/$2" log="$3" expected="$4" seen
  seen="$(paste -sd ' ' "$folder/$log")"

  if [[ "$seen" =~ ^$expected$ ]]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): $seen"
  fi
}

# A null PR fails the filter, an empty response prints nothing and a null branch prints a partial line.
broken='{"data":{"repository":{"pullRequest":null}}}'
partial='{"data":{"repository":{"pullRequest":{"state":"OPEN","headRefName":null,"mergeable":"MERGEABLE",
  "timelineItems":{"nodes":[]}}}}}'

for response in broken empty partial; do
  respond "$response-then-kick" 1 OPEN MERGEABLE
  respond "$response-then-kick" 3 OPEN MERGEABLE "$new"
done
echo "$broken" >"$work/broken-then-kick/2.json"
: >"$work/empty-then-kick/2.json"
echo "$partial" >"$work/partial-then-kick/2.json"

for response in broken empty partial; do
  check "watch-merge reports removal when $response response precedes it" "$response-then-kick" 1 "$kicked"
  check_log "watch-merge backs off 5s when read is $response" "$response-then-kick" sleeps "5"
done

gave_up="watch failed: could not read PR #1765, no longer watching, restart with WATCH_SINCE="
respond reads-run-out 1 OPEN MERGEABLE "$old"
echo "$broken" >"$work/reads-run-out/2.json"
check "watch-merge gives up with removal time when reads keep failing" reads-run-out 3 "${gave_up}2026-12-23T11:21:22Z"
check_log "watch-merge doubles back-off up to 60s when reads keep failing" reads-run-out sleeps "5 10 20 40 60 60"

respond no-removal-yet 1 OPEN MERGEABLE
echo "$broken" >"$work/no-removal-yet/2.json"
check "watch-merge gives up with start time when no removal was seen" no-removal-yet 3 "${gave_up}2026-12-23T10:00:00Z"

mkdir "$work/never-read"
echo "$broken" >"$work/never-read/1.json"
check "watch-merge gives up with start time when no read succeeds" never-read 3 "${gave_up}2026-12-23T10:00:00Z"
WATCH_SINCE=2026-12-23T09:00:00Z check "watch-merge gives up with WATCH_SINCE time when no read succeeds" never-read 3 "${gave_up}2026-12-23T09:00:00Z"

# A listener that fails at once waits out its 60s once, or 59s when a second ticks over meanwhile.
waited="(59|60)"

for number in 1 2 3 4 5 6; do
  respond listens-keep-failing "$number" OPEN MERGEABLE
done
respond listens-keep-failing 7 OPEN MERGEABLE "$new"
echo 1000 >"$work/listens-keep-failing/listen-failures"
WATCH_TIMEOUT=600 check "watch-merge reports removal when listener keeps failing" listens-keep-failing 1 "$kicked"
check_log "watch-merge listens once per read when listener keeps failing" listens-keep-failing listens "6"
check_log "watch-merge waits out wake time when listener fails at once" listens-keep-failing sleeps "$waited $waited $waited $waited $waited $waited"

# This listener fails only after its whole 1s wait, so nothing is left to sleep.
respond slow-listen-failure 1 OPEN MERGEABLE
respond slow-listen-failure 2 OPEN MERGEABLE "$new"
echo 1 >"$work/slow-listen-failure/listen-failures"
echo 1.1 >"$work/slow-listen-failure/listen-seconds"
: >"$work/slow-listen-failure/sleeps"
WATCH_WAKE_SECONDS=1 check "watch-merge reports removal when listener fails after full wait" slow-listen-failure 1 "$kicked"
check_log "watch-merge skips sleep when listener fails after full wait" slow-listen-failure sleeps ""

respond since-before-removal 1 OPEN MERGEABLE "$new"
WATCH_SINCE=2026-12-23T11:30:00Z check "watch-merge reports removal when WATCH_SINCE precedes it" since-before-removal 1 "$kicked"

respond since-after-removal 1 OPEN MERGEABLE "$new"
respond since-after-removal 2 MERGED UNKNOWN "$new" "$at_merge"
WATCH_SINCE=2026-12-23T12:00:00Z check "watch-merge skips removal when WATCH_SINCE follows it" since-after-removal 0 "$merged"

respond since-malformed 1 OPEN MERGEABLE "$new"
WATCH_SINCE="2026-12-23 11:30" check "watch-merge exits 2 when WATCH_SINCE is malformed" since-malformed 2 ""

respond still-open 1 OPEN MERGEABLE "$old"
WATCH_TIMEOUT=1 check "watch-merge exits 8 when PR stays open until timeout" still-open 8 ""

merged_to_captures="merged: PR #1765
Already up to date.
main tree: fast-forwarded to $head_sha
captures: none for 'feature/1-x' in $work/main"
respond local-branch 1 MERGED UNKNOWN

# The worktree has to go first, or its branch counts as checked out.
git -C "$work/main" worktree add -q -b feature/1-x "$work/tree"
check "watch-merge deletes local branch when its tip is merged commit" local-branch 0 "$merged_to_captures
captures: none for 'feature/1-x' in $work/tree
worktree: removed $work/tree
branch: deleted feature/1-x"

unmerged_commit="$(git -C "$work/main" -c user.name=test -c user.email=test@example.invalid \
  commit-tree -p HEAD -m unmerged "HEAD^{tree}")"
git -C "$work/main" branch feature/1-x "$unmerged_commit"
check "watch-merge keeps local branch when its tip differs from merged commit" local-branch 0 "$merged_to_captures
worktree: none for 'feature/1-x'
branch: 'feature/1-x' differs from the merged commit, left alone"

git -C "$work/main" checkout -q -B feature/1-x main
check "watch-merge keeps local branch when main tree has it checked out" local-branch 0 "merged: PR #1765
main tree: on 'feature/1-x', left alone
captures: none for 'feature/1-x' in $work/main
worktree: none for 'feature/1-x'
branch: 'feature/1-x' is checked out at $work/main, left alone"

# A leftover lock file makes git refuse the delete.
git -C "$work/main" checkout -q main
: >"$work/main/.git/refs/heads/feature/1-x.lock"
check "watch-merge exits 0 when branch delete fails" local-branch 0 "$merged_to_captures
worktree: none for 'feature/1-x'
branch: deleting feature/1-x failed, left alone"

HEAD_BRANCH=main respond main-branch 1 MERGED UNKNOWN
check "watch-merge keeps main when PR head branch is main" main-branch 0 "merged: PR #1765
Already up to date.
main tree: fast-forwarded to $head_sha
captures: none for 'main' in $work/main
worktree: none for 'main'
branch: 'main' is never deleted"

echo "passed=$passed failed=$failed"
[ "$failed" -eq 0 ]
