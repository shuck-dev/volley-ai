#!/usr/bin/env bash
# watch-ci judges each check by its latest run: a superseded cancelled run is dropped, a latest cancelled run fails.
# A stub gh serves the PR state and the check-runs fixture, so no network is touched.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/watch-ci.sh"
sha=46464bcb57ed25103860c4ba1fbedb1dd0c0e3a8
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
passed=0
failed=0

cat >"$work/gh" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  *check-runs*) jq -r "${*: -1}" "$FIXTURE" ;;
  *compare*) echo diverged ;;
  *"--json state"*) echo "${STATE:-OPEN} ${HEAD_SHA:-$SHA} ${MERGEABLE:-MERGEABLE}" ;;
  *"--json mergeable,mergeStateStatus"*)
    [ "${FINAL_MERGEABLE:-}" != unreadable ] || exit 1
    echo "${FINAL_MERGEABLE:-MERGEABLE (CLEAN)}"
    ;;
esac
STUB
chmod +x "$work/gh"

run() {
  FIXTURE="$1" SHA="$sha" PATH="$work:$PATH" WATCH_TIMEOUT="${WATCH_TIMEOUT:-5}" "$script" 1706 "$sha" 2>&1
}

check() {
  local label="$1" want_rc="$2" want_out="$3" fixture="$4" out rc
  out="$(run "$fixture")"
  rc=$?

  if [ "$rc" = "$want_rc" ] && [ "$out" = "$want_out" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): rc=$rc"
    echo "$out"
  fi
}

# DCO and the label check each ran twice with the earlier run cancelled, as on PR 1706.
cat >"$work/duplicated.json" <<'J'
{"check_runs":[
{"id":1,"name":"DCO","status":"completed","conclusion":"cancelled"},
{"id":2,"name":"Apply release category labels from PR title","status":"completed","conclusion":"cancelled"},
{"id":3,"name":"lint","status":"completed","conclusion":"success"},
{"id":4,"name":"DCO","status":"completed","conclusion":"cancelled"},
{"id":5,"name":"DCO","status":"completed","conclusion":"success"},
{"id":6,"name":"Apply release category labels from PR title","status":"completed","conclusion":"success"}
]}
J
check "watch-ci passes when cancelled runs are superseded" 0 "Apply release category labels from PR title=success
DCO=success
lint=success
sha=$sha
mergeable=MERGEABLE (CLEAN)" "$work/duplicated.json"

cat >"$work/latest-cancelled.json" <<'J'
{"check_runs":[
{"id":1,"name":"DCO","status":"completed","conclusion":"success"},
{"id":2,"name":"DCO","status":"completed","conclusion":"cancelled"},
{"id":3,"name":"lint","status":"completed","conclusion":"cancelled"}
]}
J
check "watch-ci fails when latest run is cancelled" 1 "DCO=cancelled
lint=cancelled
sha=$sha
mergeable=MERGEABLE (CLEAN)" "$work/latest-cancelled.json"

cat >"$work/failure.json" <<'J'
{"check_runs":[
{"id":1,"name":"lint","status":"completed","conclusion":"failure"},
{"id":2,"name":"DCO","status":"completed","conclusion":"skipped"}
]}
J
check "watch-ci fails when check fails beside skipped check" 1 "DCO=skipped
lint=failure
sha=$sha
mergeable=MERGEABLE (CLEAN)" "$work/failure.json"

# An older finished failure beside a newer pending run: the watch keeps waiting, so it times out and never passes early.
cat >"$work/pending-newer.json" <<'J'
{"check_runs":[
{"id":1,"name":"lint","status":"completed","conclusion":"failure"},
{"id":2,"name":"lint","status":"in_progress","conclusion":null}
]}
J
WATCH_TIMEOUT=2 check "watch-ci keeps waiting when newer run is pending" 8 "timed out after 2s with 1 of 1 checks pending" "$work/pending-newer.json"

MERGEABLE=CONFLICTING check "watch-ci fails when PR conflicts" 5 \
  "conflicting: PR #1706 conflicts with its base, stopped watching 46464bc" "$work/duplicated.json"
STATE=MERGED check "watch-ci exits 0 when PR is merged" 0 \
  "merged: PR #1706 is merged, stopped watching 46464bc" "$work/duplicated.json"
STATE=CLOSED check "watch-ci exits 0 when PR is closed" 0 \
  "closed: PR #1706 is closed, stopped watching 46464bc" "$work/duplicated.json"
HEAD_SHA=0123456789 MERGEABLE=CONFLICTING check "watch-ci exits 0 when sha is superseded" 0 \
  "superseded: PR #1706 head is now 0123456, stopped watching 46464bc" "$work/duplicated.json"

FINAL_MERGEABLE="CONFLICTING (DIRTY)" check "watch-ci fails when conflict appears after green checks" 5 "Apply release category labels from PR title=success
DCO=success
lint=success
sha=$sha
mergeable=CONFLICTING (DIRTY)
conflicting: PR #1706 conflicts with its base, stopped watching 46464bc" "$work/duplicated.json"
FINAL_MERGEABLE="CONFLICTING (DIRTY)" check "watch-ci exits 1 over 5 when late conflict follows failed check" 1 "DCO=skipped
lint=failure
sha=$sha
mergeable=CONFLICTING (DIRTY)" "$work/failure.json"

FINAL_MERGEABLE=unreadable check "watch-ci passes green checks when last mergeable read fails" 0 "Apply release category labels from PR title=success
DCO=success
lint=success
sha=$sha
mergeable=UNKNOWN" "$work/duplicated.json"

echo "passed=$passed failed=$failed"
[ "$failed" -eq 0 ]
