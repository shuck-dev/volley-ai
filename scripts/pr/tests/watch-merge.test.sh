#!/usr/bin/env bash
# watch-merge reads queue removals from the PR's timeline, so one between two reads is still reported.
# A stub gh serves one fixture per read and a throwaway repository stands in for the main tree.
set -uo pipefail

# A commit hook exports GIT_DIR and friends, which would point the script's git calls at this repository.
# shellcheck disable=SC2046 # one variable name per word
unset $(git rev-parse --local-env-vars) LINEAR_API_KEY WATCH_REPO WATCH_WAKE_SECONDS

script="$(cd "$(dirname "$0")/.." && pwd)/watch-merge.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
passed=0
failed=0

git init -q -b main "$work/origin"
git -C "$work/origin" -c user.name=test -c user.email=test@example.invalid commit -q --allow-empty -m start
git clone -q "$work/origin" "$work/main"
head_sha="$(git -C "$work/main" rev-parse --short HEAD)"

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
  echo "${*: -1}" >>"$READS/timeouts"
  exit 8
fi
STUB
chmod +x "$work/gh"

# Writes one read's response: case name, read number, state, mergeable, then removals as time=reason.
respond() {
  local folder="$work/$1" number="$2" state="$3" mergeable="$4" nodes
  shift 4
  mkdir -p "$folder"
  nodes="$(printf '%s\n' "$@" | jq -R 'select(. != "") | split("=") | {createdAt: .[0], reason: .[1]}' | jq -s .)"
  jq -n --arg state "$state" --arg mergeable "$mergeable" --argjson nodes "$nodes" \
    '{data: {repository: {pullRequest: {state: $state, headRefName: "feature/1-x", mergeable: $mergeable,
      timelineItems: {nodes: $nodes}}}}}' >"$folder/$number.json"
}

check() {
  local label="$1" expected_exit_code="$2" expected_output="$3" output exit_code
  echo 0 >"$work/$label/count"
  output="$(READS="$work/$label" PATH="$work:$PATH" WATCH_MAIN_TREE="$work/main" WATCH_TIMEOUT="${WATCH_TIMEOUT:-5}" \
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
worktree: none for 'feature/1-x'"
old="2026-12-23T11:21:22Z=failed_checks"
new="2026-12-23T11:58:39Z=failed_checks"
at_merge="2026-12-23T12:30:00Z=merged"
kicked="dequeued: PR #1765 left the merge queue at 2026-12-23T11:58:39Z (failed_checks)"

respond between-reads 1 OPEN MERGEABLE
respond between-reads 2 OPEN MERGEABLE "$new"
check between-reads 1 "$kicked"

respond after-an-old-one 1 OPEN MERGEABLE "$old"
respond after-an-old-one 2 OPEN MERGEABLE "$old" "$new"
check after-an-old-one 1 "$kicked"

respond old-at-start 1 OPEN MERGEABLE "$old"
respond old-at-start 2 OPEN MERGEABLE "$old"
respond old-at-start 3 MERGED UNKNOWN "$old" "$at_merge"
check old-at-start 0 "$merged"

respond kick-then-merge 1 OPEN MERGEABLE
respond kick-then-merge 2 MERGED UNKNOWN "$new" "$at_merge"
check kick-then-merge 0 "$kicked
$merged"

respond ordinary-merge 1 OPEN MERGEABLE
respond ordinary-merge 2 MERGED UNKNOWN "$at_merge"
check ordinary-merge 0 "$merged"

# The removal for a merge can be read while the PR still shows as open.
respond removal-before-merge 1 OPEN MERGEABLE
respond removal-before-merge 2 OPEN MERGEABLE "$at_merge"
respond removal-before-merge 3 MERGED UNKNOWN "$at_merge"
check removal-before-merge 0 "$merged"

respond kick-then-close 1 OPEN MERGEABLE
respond kick-then-close 2 CLOSED UNKNOWN "$new"
check kick-then-close 1 "$kicked
closed: PR #1765 closed without merging"

respond kick-for-conflict 1 OPEN MERGEABLE
respond kick-for-conflict 2 OPEN CONFLICTING "2026-12-23T11:58:39Z=merge_conflict"
check kick-for-conflict 1 "dequeued: PR #1765 left the merge queue at 2026-12-23T11:58:39Z (merge_conflict)"

respond manual-removal 1 OPEN MERGEABLE
respond manual-removal 2 OPEN MERGEABLE "2026-12-23T11:58:39Z=manual"
check manual-removal 1 "dequeued: PR #1765 left the merge queue at 2026-12-23T11:58:39Z (manual)"

respond conflicting 1 OPEN CONFLICTING "$old"
check conflicting 0 "conflicting: PR #1765 conflicts with its base, stopped watching"

respond default-wake 1 OPEN MERGEABLE
respond default-wake 2 MERGED UNKNOWN
WATCH_TIMEOUT=600 check default-wake 0 "$merged"

if [ "$(cat "$work/default-wake/timeouts")" = "60s" ]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (default wake): $(cat "$work/default-wake/timeouts")"
fi

respond still-open 1 OPEN MERGEABLE "$old"
WATCH_TIMEOUT=1 check still-open 8 ""

echo "passed=$passed failed=$failed"
[ "$failed" -eq 0 ]
