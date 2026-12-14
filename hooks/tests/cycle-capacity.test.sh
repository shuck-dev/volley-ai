#!/usr/bin/env bash
# The cycle capacity gate, with the Linear API stubbed by a fake curl on the PATH.
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/cycle-capacity.sh"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
passed=0
failed=0

# The fake curl answers by the query it is sent: the issue lookup, the cycle list or the issue list.
cat > "$workdir/curl" <<'STUB'
#!/usr/bin/env bash
[ -z "${STUB_FAIL:-}" ] || exit 22
body="$*"
case "$body" in
  *"issues(first"*) cat "$STUB_ISSUES" ;;
  *"issue(id"*) cat "$STUB_ISSUE" ;;
  *) cat "$STUB_CYCLES" ;;
esac
STUB
chmod +x "$workdir/curl"

export PATH="$workdir:$PATH"
export LINEAR_API_KEY="test-key"
export STUB_ISSUES="$workdir/issues.json" STUB_ISSUE="$workdir/issue.json" STUB_CYCLES="$workdir/cycles.json"
unset STUB_FAIL

# A past cycle that completed some count, with the given history ending in that count.
past_cycle() { jq -n --argjson number "$1" --argjson completed "$2" \
  '{id: "id-\($number)", number: $number, name: null, isActive: false, isFuture: false, completedScopeHistory: [0, $completed]}'; }
future_cycle() { jq -n --argjson number "$1" \
  '{id: "id-\($number)", number: $number, name: null, isActive: false, isFuture: true, completedScopeHistory: [0]}'; }
active_cycle() { jq -n --argjson number "$1" \
  '{id: "id-\($number)", number: $number, name: null, isActive: true, isFuture: false, completedScopeHistory: [0, 15]}'; }

# Capacity here is (35 + 11 + 10) / 3 = 18.67: cycles 12 to 17 completed 0 or 2 and are skipped.
jq -n --argjson cycles "$(jq -n \
  --argjson c10 "$(past_cycle 10 10)" --argjson c11 "$(past_cycle 11 11)" --argjson c12 "$(past_cycle 12 2)" \
  --argjson c17 "$(past_cycle 17 0)" --argjson c18 "$(past_cycle 18 35)" --argjson c19 "$(active_cycle 19)" \
  --argjson c20 "$(future_cycle 20)" --argjson c21 "$(future_cycle 21)" --argjson c22 "$(future_cycle 22)" \
  '[$c10, $c11, $c12, $c17, $c18, $c19, $c20, $c21, $c22]')" \
  '{data: {teams: {nodes: [{key: "SH", cycles: {nodes: $cycles}}]}}}' > "$STUB_CYCLES"

# Writes the issue list: a count of live issues for each given cycle, plus one Duplicate and one Canceled in each.
stub_issue_counts() {
  local nodes='[]' spec number count

  for spec in "$@"; do
    number="${spec%%:*}"
    count="${spec##*:}"
    nodes="$(jq -c --argjson number "$number" --argjson count "$count" '
      . + [range($count) | {cycle: {number: $number}, state: {name: "Ready", type: "unstarted"}}]
        + [{cycle: {number: $number}, state: {name: "Duplicate", type: "canceled"}},
           {cycle: {number: $number}, state: {name: "Canceled", type: "canceled"}}]' <<<"$nodes")"
  done
  jq -n --argjson nodes "$nodes" '{data: {issues: {pageInfo: {hasNextPage: false, endCursor: null}, nodes: $nodes}}}' > "$STUB_ISSUES"
}

stub_existing_issue() {
  jq -n --argjson cycle "$1" --arg project "$2" --argjson labels "${3:-[]}" \
    '{data: {issue: {team: {key: "SH"}, cycle: (if $cycle == null then null else {number: $cycle} end), project: {name: $project},
      labels: {nodes: ($labels | map({name: .}))}}}}' > "$STUB_ISSUE"
}

# Prints the deny reason, or nothing when the hook allows the save.
run() {
  jq -n --argjson input "$1" '{hook_event_name: "PreToolUse", tool_name: "mcp__linear__save_issue", tool_input: $input}' \
    | "$hook" 2>"$workdir/stderr" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty'
}

# Prints the PostToolUse additionalContext, or nothing when the hook stays silent.
run_post() {
  jq -n --argjson input "$1" '{hook_event_name: "PostToolUse", tool_name: "mcp__linear__save_issue", tool_input: $input}' \
    | "$hook" 2>"$workdir/stderr" | jq -r '.hookSpecificOutput.additionalContext // empty'
}

expect() {
  local label="$1" pattern="$2" got="$3"

  if { [ -z "$pattern" ] && [ -z "$got" ]; } || { [ -n "$pattern" ] && [[ "$got" == *$pattern* ]]; }; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted [$pattern], got [$got]"
  fi
}

expect_absent() {
  local label="$1" pattern="$2" got="$3"

  if [[ "$got" != *$pattern* ]]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted no [$pattern], got [$got]"
  fi
}

new_issue() { jq -n --arg cycle "$1" '{team: "Shuck", title: "t", cycle: $cycle}'; }

stub_issue_counts 20:30 21:5 22:3
reason="$(run "$(new_issue 20)")"
expect "full next cycle denied" "Cycle 20 is full: 30 issues against a capacity of 18.7" "$reason"
expect "full next cycle names the roll-forward cycle" "Cycle 21 has room" "$reason"

stub_issue_counts 20:30 21:19 22:3
expect "roll-forward skips a full cycle" "Cycle 22 has room" "$(run "$(new_issue 20)")"

stub_issue_counts 20:30 21:19 22:25
expect "no later cycle with room names the Vault" "Vault" "$(run "$(new_issue 20)")"

stub_issue_counts 20:18 21:5 22:3
expect "cycle under capacity allowed" "" "$(run "$(new_issue 20)")"

stub_issue_counts 20:19 21:5 22:3
expect "cycle over the fractional capacity denied" "Cycle 20 is full: 19 issues" "$(run "$(new_issue 20)")"

stub_issue_counts 20:5 21:5 22:3
expect "duplicate and canceled issues do not count" "" "$(run "$(new_issue 20)")"

stub_issue_counts 19:40 20:5
expect "current cycle allowed when over capacity" "" "$(run "$(new_issue 19)")"

# A later target while an earlier upcoming cycle has room.
stub_issue_counts 20:18 21:5 22:3
reason="$(run "$(new_issue 22)")"
expect "earlier cycle with room denies a later target" "Cycle 20 has room (18 issues against a capacity of 18.7); file it there." "$reason"

stub_issue_counts 20:30 21:5 22:3
expect "earliest cycle with room is named" "Cycle 21 has room (5 issues" "$(run "$(new_issue 22)")"

stub_issue_counts 20:30 21:25 22:3
expect "all earlier cycles full allows the later target" "" "$(run "$(new_issue 22)")"

stub_issue_counts 20:18 21:5 22:3
expect "current cycle target allowed with room ahead" "" "$(run "$(new_issue 19)")"
expect "spike label skips the earlier-cycle check" "" "$(run '{"team": "Shuck", "title": "t", "cycle": "22", "labels": ["Spike"]}')"
expect "spike addLabels skips the earlier-cycle check" "" "$(run '{"team": "Shuck", "title": "t", "cycle": "22", "addLabels": ["spike"]}')"
expect "other label keeps the earlier-cycle check" "Cycle 20 has room" "$(run '{"team": "Shuck", "title": "t", "cycle": "22", "labels": ["Bug"]}')"

stub_existing_issue null "Pipeline" '["spike"]'
expect "spike label on the existing issue skips the check" "" "$(run '{"id": "SH-9", "cycle": "22"}')"
stub_existing_issue null "Pipeline"
expect "existing issue without the label keeps the check" "Cycle 20 has room" "$(run '{"id": "SH-9", "cycle": "22"}')"

stub_issue_counts 20:30 21:5
stub_existing_issue 20 "Pipeline"
expect "a save into the cycle the issue is already in is allowed" "" "$(run '{"id": "SH-9", "cycle": "20"}')"

stub_existing_issue 21 "Pipeline"
expect "moving an issue into a full cycle denied" "Cycle 20 is full" "$(run '{"id": "SH-9", "cycle": "20"}')"

stub_existing_issue null "Open Source Release"
expect "open source release issue denied a cycle" "Open Source Release" "$(run '{"id": "SH-9", "cycle": "21"}')"
expect "open source release on create denied a cycle" "Open Source Release" "$(run '{"team": "Shuck", "title": "t", "project": "Open Source Release", "cycle": "21"}')"

expect "no cycle argument allowed" "" "$(run '{"id": "SH-9", "state": "Done"}')"
expect "cycle cleared allowed" "" "$(run '{"id": "SH-9", "cycle": null}')"

stub_issue_counts 19:23 20:30 21:17 22:19
reason="$(run "$(new_issue 20)")"
expect "deny reason carries the running total of the current cycle" "Cycle 19: 23 of 18.7, room for 0" "$reason"
expect "deny reason carries the running total of an upcoming cycle" "Cycle 21: 17 of 18.7, room for 2" "$reason"
expect "deny reason carries the running total of the last cycle" "Cycle 22: 19 of 18.7, room for 0" "$reason"

stub_issue_counts 19:23 20:17 21:5 22:19
post="$(run_post "$(new_issue 20)")"
expect "post hook reports the totals after an allowed save" "Cycle 20: 17 of 18.7, room for 2" "$post"
expect "post hook reports every upcoming cycle" "Cycle 21: 5 of 18.7, room for 14" "$post"
expect "post hook graduates into a cycle with room from the next" "Cycle 20 has room for 2: graduate issues into it from cycle 21." "$post"
expect "post hook graduates each cycle with room" "Cycle 21 has room for 14: graduate issues into it from cycle 22." "$post"
expect "post hook states the graduation order" "highest priority first, then oldest" "$post"
expect_absent "post hook leaves a full cycle out of graduation" "Cycle 22 has room" "$post"
expect_absent "post hook never refills the current cycle" "Cycle 19 has room" "$post"

stub_issue_counts 19:5 20:30 21:30 22:5
post="$(run_post "$(new_issue 20)")"
expect "post hook graduates the last cycle from the Vault" "Cycle 22 has room for 14: graduate issues into it from the Vault." "$post"
expect_absent "post hook skips the current cycle with room" "Cycle 19 has room" "$post"

stub_issue_counts 19:5 20:30 21:30 22:25
expect_absent "post hook names no graduation when every upcoming cycle is full" "Graduation" "$(run_post "$(new_issue 20)")"

stub_issue_counts 19:23 20:17 21:5 22:19
expect "post hook reports a save into the current cycle" "Cycle 19: 23 of 18.7, room for 0" "$(run_post "$(new_issue 19)")"
expect "post hook stays silent with no cycle set" "" "$(run_post '{"id": "SH-9", "state": "Done"}')"
expect "post hook reports a save into a full cycle" "Cycle 22: 19 of 18.7" "$(run_post "$(new_issue 22)")"
expect "post hook ignores another tool" "" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_input: {command: "ls"}}' | "$hook" | jq -r '.hookSpecificOutput.additionalContext // empty')"
export STUB_FAIL=1
post="$(run_post "$(new_issue 20)")"
unset STUB_FAIL
expect "post hook fails open on an API failure" "" "$post"

expect "cycle named by id resolved" "Cycle 20 is full" "$(stub_issue_counts 20:30 21:5; run '{"team": "Shuck", "title": "t", "cycle": "id-20"}')"

stub_issue_counts 20:30 21:5
export STUB_FAIL=1
reason="$(run "$(new_issue 20)")"
unset STUB_FAIL
expect "API failure fails open" "" "$reason"
expect "API failure leaves a note on stderr" "allowing the save unchecked" "$(cat "$workdir/stderr")"

reason="$(LINEAR_API_KEY='' run "$(new_issue 20)")"
expect "missing API key fails open" "" "$reason"

expect "unknown cycle fails open" "" "$(run "$(new_issue 99)")"

expect "other tool passes" "" "$(jq -n '{hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: {command: "ls"}}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty')"

echo "cycle-capacity: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
