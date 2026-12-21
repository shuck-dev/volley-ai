#!/usr/bin/env bash
# The cycle capacity gate, with the Linear API stubbed by a fake curl on the PATH.
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/cycle-capacity.py"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
passed=0
failed=0

# The fake curl answers by the query it is sent, and filters a project lookup the way Linear does.
cat > "$workdir/curl" <<'STUB'
#!/usr/bin/env bash
[ -z "${STUB_FAIL:-}" ] || exit 22
body="$*"
jq -c . <<<"${*: -1}" >> "$STUB_LOG" 2>/dev/null
case "$body" in
  *LabelNamesById*) cat "$STUB_LABELS" ;;
  *RecentIssueMoves*) [ -z "${STUB_FAIL_RECENT:-}" ] || exit 22; cat "$STUB_RECENT" ;;
  *ProjectByReference*) jq -c --slurpfile projects "$STUB_PROJECTS" '
    def matches($project):
      (has("name") and (.name.eqIgnoreCase | ascii_downcase) == ($project.name | ascii_downcase))
      or (has("slugId") and .slugId.eq == $project.slugId)
      or (has("customIdentifier") and (.customIdentifier.eqIgnoreCase | ascii_downcase) == (($project.customIdentifier // "") | ascii_downcase))
      or (has("id") and .id.eq == $project.id);
    .variables.filter.or as $clauses
    | {data: {projects: {nodes: [$projects[0][] | . as $project | select($clauses | any(.[]; matches($project)))
        | {id, name, priority}]}}}' <<<"${*: -1}" ;;
  *BulkIssueById*)
    jq -c --slurpfile nodes "$STUB_BULK_ISSUES" '
      if (((.query // "") | test("issue\\(id: \\$id\\)")) | not)
         or (.variables.id == null) or (.variables.ids != null) then {errors: [{message: "unexpected bulk issue query"}]}
      elif ($nodes[0] | type) != "array" then {data: {}}
      else
        .variables.id as $id
        | [$nodes[0][] | select(((.id // "") | ascii_downcase) == ($id | ascii_downcase)
            or ((.identifier // "") | ascii_downcase) == ($id | ascii_downcase))] as $matches
        | {data: {issue: ($matches[0] // null)}}
      end' <<<"${*: -1}" ;;
  *"issues(first"*) cat "$STUB_ISSUES" ;;
  *"issue(id"*) cat "$STUB_ISSUE" ;;
  *) cat "$STUB_CYCLES" ;;
esac
STUB
chmod +x "$workdir/curl"

export PATH="$workdir:$PATH"
export LINEAR_API_KEY="test-key"
export STUB_ISSUES="$workdir/issues.json" STUB_ISSUE="$workdir/issue.json" STUB_CYCLES="$workdir/cycles.json"
export STUB_RECENT="$workdir/recent.json" STUB_PROJECTS="$workdir/projects.json"
export STUB_LABELS="$workdir/labels.json" STUB_LOG="$workdir/requests.log"
export STUB_BULK_ISSUES="$workdir/bulk-issues.json"
# The clock starts at the first instant of cycle 19, so the current cycle has its whole length left.
export CYCLE_CAPACITY_NOW="2026-12-07T00:00:00+00:00"
unset STUB_FAIL STUB_FAIL_RECENT

jq -n '[
  {id: "74ef042b-fe81-4445-9020-68721de2506b", name: "Automation", slugId: "bf4a74d1d300", priority: 2, customIdentifier: "P-SH-7"},
  {id: "0f3c1d2e-5a6b-4c7d-8e9f-a0b1c2d3e4f5", name: "Core", slugId: "aa11bb22cc33", priority: 1},
  {id: "1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d", name: "Pluck", slugId: "3d894846c76d", priority: 3},
  {id: "2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e", name: "Menus", slugId: "fffd5ed0f44d", priority: 4},
  {id: "3c4d5e6f-7a8b-4c9d-8e1f-2a3b4c5d6e7f", name: "Timeout", slugId: "85da945d14ba", priority: 0},
  {id: "4d5e6f7a-8b9c-4d0e-9f2a-3b4c5d6e7f80", name: "Shipments", slugId: "a17e874635b6", priority: 4},
  {id: "5e6f7a8b-9c0d-4e1f-8a3b-4c5d6e7f8091", name: "Open Source Release", slugId: "c0ffee123456", priority: 3}
]' > "$STUB_PROJECTS"
jq -n '{data: {issues: {pageInfo: {hasNextPage: false}, nodes: []}}}' > "$STUB_RECENT"
printf '[]\n' > "$STUB_BULK_ISSUES"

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

# Gives each cycle the two weeks that follow cycle 19's, which starts on 2026-12-07.
jq '("2026-12-07" | strptime("%Y-%m-%d") | mktime) as $start
  | def day($offset): $start + $offset * 86400 | strftime("%Y-%m-%dT00:00:00.000Z");
  .data.teams.nodes[0].cycles.nodes |= map(if .number >= 19
    then . + {startsAt: day((.number - 19) * 14), endsAt: day((.number - 19) * 14 + 13)} else . end)' \
  "$STUB_CYCLES" > "$workdir/dated.json" && mv "$workdir/dated.json" "$STUB_CYCLES"

# Writes the issue list: a count of live issues for each given cycle, plus one finished issue of each kind in each.
# A spec is cycle:count, or cycle:count:no_project when that many of the live issues have no project.
# The excluded issues have no project, so they would push a cycle over its no-project cap if they counted.
stub_issue_counts() {
  local nodes='[]' spec number count no_project

  for spec in "$@"; do
    IFS=: read -r number count no_project <<<"$spec"
    nodes="$(jq -c --argjson number "$number" --argjson count "$count" --argjson no_project "${no_project:-0}" '
      . + [range($count) | {cycle: {number: $number}, state: {name: "Ready", type: "unstarted"},
             project: (if . < $no_project then null else {name: "Core", priority: 1} end)}]
        + [{cycle: {number: $number}, state: {name: "Duplicate", type: "canceled"}, project: null},
           {cycle: {number: $number}, state: {name: "Canceled", type: "canceled"}, project: null},
           {cycle: {number: $number}, state: {name: "Retired", type: "unstarted"}, project: null},
           {cycle: {number: $number}, state: {name: "Completed", type: "completed"}, project: null},
           {cycle: {number: $number}, state: {name: "Closed", type: "completed"}, project: null},
           {cycle: {number: $number}, state: {name: "Closed", type: "started"}, project: null}]' <<<"$nodes")"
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
  jq -n --argjson input "$1" --arg tool "${TOOL:-mcp__linear__save_issue}" '{hook_event_name: "PreToolUse", tool_name: $tool, tool_input: $input}' \
    | "$hook" 2>"$workdir/stderr" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty'
}

# Prints the PostToolUse additionalContext, or nothing when the hook stays silent.
run_post() {
  jq -n --argjson input "$1" --arg tool "${TOOL:-mcp__linear__save_issue}" '{hook_event_name: "PostToolUse", tool_name: $tool, tool_input: $input}' \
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

stub_issue_counts 20:18 21:5 22:3
expect "completed and closed issues do not count toward the cap" "" "$(run "$(new_issue 20)")"

stub_issue_counts 20:18 21:5 22:3
expect_absent "completed and closed issues are left out of the running totals" "Cycle 20: 2" "$(run_post "$(new_issue 20)")"
expect "the running totals count only the live issues" "Cycle 20: 18 of" "$(run_post "$(new_issue 20)")"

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

stub_issue_counts 20:10:5 21:5
stub_existing_issue null "Open Source Release"
expect "clearing open source release lets the issue into a cycle" "" "$(run '{"id": "SH-9", "cycle": "20", "project": null}')"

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

menus='{"name": "Menus", "priority": 4}'
shipments='{"name": "Shipments", "priority": 4}'
automation='{"name": "Automation", "priority": 2}'
timeout_project='{"name": "Timeout", "priority": 0}'
moved_out_of_20='[{"from": "id-20", "to": "id-21", "ago": 10}]'

# One recently changed issue with its current cycle id, its cycle changes and how long ago it was created.
recent_issue() {
  jq -n --arg id "$1" --argjson project "$2" --argjson cycle "$3" --argjson changes "$4" \
    --arg type "${5:-unstarted}" --argjson created "${6:-600}" '
    def ago: (now - . * 60 | floor) | strftime("%Y-%m-%dT%H:%M:%S.000Z");
    {id: $id, identifier: $id, createdAt: ($created | ago), archivedAt: null, state: {name: "Ready", type: $type},
     cycle: (if $cycle == null then null else {id: $cycle} end), project: $project,
     history: {pageInfo: {hasNextPage: false},
               nodes: ($changes | map({createdAt: (.ago | ago), fromCycleId: .from, toCycleId: .to}))}}'
}

stub_recent() {
  jq -n --argjson nodes "$1" '{data: {issues: {pageInfo: {hasNextPage: false}, nodes: $nodes}}}' > "$STUB_RECENT"
}

swap_in() { jq -n --arg project "$1" '{team: "Shuck", title: "t", cycle: "20", project: $project}'; }

# Cycle 20 stands full at 23 issues, the given nodes among them.
stub_full_cycle_twenty() {
  local nodes
  nodes="$(jq -c '. + [range(23 - length) | {cycle: {number: 20}, state: {name: "Doing", type: "started"}}]' <<<"$1")"
  jq -n --argjson nodes "$nodes" '{data: {issues: {pageInfo: {hasNextPage: false, endCursor: null}, nodes: (
    $nodes + [range(5) | {cycle: {number: 21}, state: {name: "Ready", type: "unstarted"}}]
  )}}}' > "$STUB_ISSUES"
}

cycle_twenty_issue() {
  jq -n --arg id "$1" --arg title "$2" --argjson project "$3" --argjson priority "$4" --arg type "${5:-unstarted}" \
    '{identifier: $id, title: $title, priority: $priority, project: $project, cycle: {number: 20}, state: {name: "Ready", type: $type}}'
}

stub_issue_counts 20:23 21:5
stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20")]"
expect "a lower-priority project moved out lets a higher one in" "" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 null '"id-21"' "$moved_out_of_20")]"
expect "a move out with no project lets any project in" "" "$(run "$(swap_in Menus)")"

stub_recent "[$(recent_issue SH-1 "$timeout_project" '"id-21"' "$moved_out_of_20")]"
expect "a project with no priority ranks below Low" "" "$(run "$(swap_in Menus)")"
expect "a project with no priority ranks below High" "" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" null "$moved_out_of_20")]"
expect "a move out to no cycle lets one in" "" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20")]"
expect "an equal priority in another project does not qualify" "Cycle 20 is full" "$(run "$(swap_in Shipments)")"
expect "the same project does not qualify" "Cycle 20 is full" "$(run "$(swap_in Menus)")"

stub_recent "[$(recent_issue SH-1 "$automation" '"id-21"' "$moved_out_of_20")]"
expect "a lower priority incoming project does not qualify" "Cycle 20 is full" "$(run "$(swap_in Menus)")"

stub_recent "[$(recent_issue SH-1 null '"id-21"' "$moved_out_of_20")]"
expect "an incoming issue with no project does not qualify" "Cycle 20 is full" "$(run '{"team": "Shuck", "title": "t", "cycle": "20"}')"
expect "an incoming project cleared on the save does not qualify" "Cycle 20 is full" "$(stub_existing_issue 21 Automation; run '{"id": "SH-9", "cycle": "20", "project": null}')"

stub_existing_issue 21 "Automation"
expect "the project of the existing issue is the incoming project" "" "$(run '{"id": "SH-9", "cycle": "20"}')"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20")]"
expect "the project given by name ignores case" "" "$(run "$(swap_in automation)")"
expect "the project given by id" "" "$(run "$(swap_in 74ef042b-fe81-4445-9020-68721de2506b)")"
expect "the project given by slug id" "" "$(run "$(swap_in bf4a74d1d300)")"
expect "the project given by slug" "" "$(run "$(swap_in automation-bf4a74d1d300)")"
expect "the project given by identifier" "" "$(run "$(swap_in P-SH-7)")"
expect "an unknown project is denied with a note" "Cycle 20 is full" "$(run "$(swap_in Nonsense)")"
expect "an unknown project leaves a note on stderr" "could not resolve the project Nonsense" "$(cat "$workdir/stderr")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20"), $(recent_issue SH-2 "$menus" '"id-20"' '[{"from": "id-22", "to": "id-20", "ago": 5}]' unstarted 300)]"
expect "one move out lets only one issue in" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20"), $(recent_issue SH-2 "$menus" '"id-20"' '[{"from": "id-22", "to": "id-20", "ago": 5}]' unstarted 300 | jq '.archivedAt = "2026-12-17T10:00:00.000Z"')]"
expect "an archived issue moved into the cycle does not count as moved in" "" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20"), $(recent_issue SH-2 "$menus" '"id-20"' '[]' unstarted 5)]"
expect "an issue created in the cycle uses up the move out" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20"), $(recent_issue SH-2 "$shipments" '"id-22"' '[{"from": "id-20", "to": "id-22", "ago": 8}]')]"
expect "two moves out let one issue in" "" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-20"' '[{"from": "id-20", "to": "id-21", "ago": 20}, {"from": "id-21", "to": "id-20", "ago": 10}]')]"
expect "an issue moved out and back leaves no credit" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' '[{"from": null, "to": "id-20", "ago": 30}, {"from": "id-20", "to": "id-21", "ago": 10}]')]"
expect "an issue that entered and left the cycle leaves no credit" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' '[{"from": "id-20", "to": "id-21", "ago": 90}]')]"
expect "a move out before the window leaves no credit" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' '[{"from": "id-20", "to": "id-21", "ago": 90}, {"from": "id-21", "to": "id-20", "ago": 70}, {"from": "id-20", "to": "id-21", "ago": 10}]')]"
expect "only the changes inside the window count" "" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20" completed)]"
expect "a completed issue is not a move out" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20" canceled)]"
expect "a canceled issue is not a move out" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20" | jq '.archivedAt = "2026-12-17T10:00:00.000Z"')]"
expect "an archived issue is not a move out" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent "[$(recent_issue SH-9 "$menus" '"id-21"' "$moved_out_of_20")]"
expect "the incoming issue itself is not the move out" "Cycle 20 is full" "$(stub_existing_issue 21 Automation; run '{"id": "sh-9", "cycle": "20"}')"

stub_issue_counts 20:10 21:23
stub_recent "[$(recent_issue SH-1 "$menus" '"id-22"' '[{"from": "id-21", "to": "id-22", "ago": 10}]')]"
expect "an earlier cycle with room still denies a swap" "Cycle 20 has room" "$(run '{"team": "Shuck", "title": "t", "cycle": "21", "project": "Automation"}')"

stub_issue_counts 20:23 21:5
stub_recent "[$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20")]"
export STUB_FAIL_RECENT=1
reason="$(run "$(swap_in Automation)")"
unset STUB_FAIL_RECENT
expect "a failed move lookup denies the full cycle" "Cycle 20 is full" "$reason"
expect "a failed move lookup leaves a note on stderr" "could not read the recent cycle moves" "$(cat "$workdir/stderr")"

jq -n --argjson node "$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20")" \
  '{data: {issues: {pageInfo: {hasNextPage: true}, nodes: [$node]}}}' > "$STUB_RECENT"
expect "too many recent issues denies the full cycle" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

jq -n --argjson node "$(recent_issue SH-1 "$menus" '"id-21"' "$moved_out_of_20" | jq '.history.pageInfo.hasNextPage = true')" \
  '{data: {issues: {pageInfo: {hasNextPage: false}, nodes: [$node]}}}' > "$STUB_RECENT"
expect "a truncated history denies the full cycle" "Cycle 20 is full" "$(run "$(swap_in Automation)")"

stub_recent '[]'
stub_issue_counts 20:18 21:5
expect "a cycle with room needs no swap" "" "$(run "$(swap_in Automation)")"
stub_issue_counts 20:23 21:5
expect "an Open Source Release issue still takes no cycle" "Open Source Release" "$(run "$(swap_in "Open Source Release")")"

nodes="[$(cycle_twenty_issue SH-11 "Tidy menus" "$menus" 2), $(cycle_twenty_issue SH-12 "Loose chore" null 3),
  $(cycle_twenty_issue SH-13 "Sign work" "$timeout_project" 1), $(cycle_twenty_issue SH-14 "Sign polish" "$menus" 0),
  $(cycle_twenty_issue SH-15 "Core work" '{"name": "Core", "priority": 1}' 1), $(cycle_twenty_issue SH-16 "Same band" "$automation" 4),
  $(cycle_twenty_issue SH-17 "Started work" null 3 started), $(cycle_twenty_issue SH-18 "Pluck work" '{"name": "Pluck", "priority": 3}' 2),
  $(cycle_twenty_issue SH-19 "Ship it" "$shipments" 4), $(cycle_twenty_issue SH-20 "Pack it" "$shipments" 3)]"
stub_full_cycle_twenty "$nodes"
reason="$(run "$(swap_in Automation)")"
expect "the deny names the incoming project and its priority" "this issue's project, Automation, has High priority" "$reason"
expect "the deny lists no project first, then no priority, then Low by lowest issue priority" \
  'SH-12 "Loose chore", no project'$'\n''  SH-13 "Sign work", Timeout, no priority'$'\n''  SH-14 "Sign polish", Menus, Low priority'$'\n''  SH-19 "Ship it", Shipments, Low priority'$'\n''  SH-20' "$reason"
expect_absent "the deny caps the list at five issues" "SH-11" "$reason"
expect_absent "the deny cap drops the highest-ranked project last" "SH-18" "$reason"
expect_absent "the deny leaves out an issue in the same band" "SH-16" "$reason"
expect_absent "the deny leaves out a higher-priority project" "SH-15" "$reason"
expect_absent "the deny leaves out a started issue" "SH-17" "$reason"
expect "the deny keeps the running totals" "Cycle 20: 23 of 18.7, room for 0" "$reason"
expect "the deny keeps the roll-forward advice" "Cycle 21 has room" "$reason"

stub_full_cycle_twenty "[$(cycle_twenty_issue SH-15 "Core work" '{"name": "Core", "priority": 1}' 1)]"
expect "the deny says when nothing can make way" "nothing can make way" "$(run "$(swap_in Automation)")"
expect "the deny says an issue with no project cannot swap" "A swap needs this issue in a project" "$(run '{"team": "Shuck", "title": "t", "cycle": "20"}')"

# The no-project cap: 30% of a capacity of 18.67 rounds to 6 no-project issues per future cycle.
stub_issue_counts 20:10:5 21:5
expect "a sixth no-project issue fits a cycle with room" "" "$(run "$(new_issue 20)")"

stub_issue_counts 20:10:6 21:5
reason="$(run "$(new_issue 20)")"
expect "a seventh no-project issue is denied" "Cycle 20 has reached its no-project cap: 6 no-project issues against a cap of 6, 30% of a capacity of 18.7" "$reason"
expect "the no-project deny names the split" "70% project issues and 30% no-project issues" "$reason"
expect "the no-project deny names the next cycle with room" "Cycle 21 has room (5 issues); file it there." "$reason"
expect "the no-project deny keeps the running totals" "Cycle 20: 10 of 18.7, room for 9, no project 6 of 6" "$reason"
expect "a project issue fits when the no-project cap is reached" "" "$(run '{"team": "Shuck", "title": "t", "cycle": "20", "project": "Automation"}')"

stub_existing_issue 21 "Automation"
expect "a project cleared on the save counts as no-project" "no-project cap" "$(run '{"id": "SH-9", "cycle": "20", "project": null}')"
stub_existing_issue 21 ""
expect "an existing no-project issue moving in counts" "no-project cap" "$(run '{"id": "SH-9", "cycle": "20"}')"
stub_existing_issue 20 ""
expect "a no-project issue staying in its cycle is allowed" "" "$(run '{"id": "SH-9", "cycle": "20"}')"

stub_issue_counts 20:10:5 21:5
stub_existing_issue 20 "Automation"
expect "clearing a project in its cycle fits under the cap" "" "$(run '{"id": "SH-9", "cycle": "20", "project": null}')"

stub_issue_counts 20:20:5 21:5
stub_existing_issue 20 "Automation"
expect "clearing a project in a full cycle still fits under the cap" "" "$(run '{"id": "SH-9", "cycle": "20", "project": null}')"

stub_issue_counts 20:10:6 21:5
stub_existing_issue 20 "Automation"
expect "clearing a project in its cycle is denied at the cap" "no-project cap" "$(run '{"id": "SH-9", "cycle": "20", "project": null}')"

stub_issue_counts 20:10:5 21:5
expect "duplicate, canceled and retired issues do not count toward the cap" "" "$(run "$(new_issue 20)")"

stub_issue_counts 19:10:10 20:10:6 21:5
expect "the current cycle takes a no-project issue past the cap" "" "$(run "$(new_issue 19)")"

expect "a no-project issue skips an earlier cycle at its cap" "" "$(run "$(new_issue 21)")"
stub_issue_counts 20:10:6 21:10:6 22:3
expect "the no-project roll-forward skips a cycle at its cap" "Cycle 22 has room (3 issues)" "$(run "$(new_issue 20)")"

# CreateIssue and UpdateIssue send objects for the team, cycle, labels and project.
TOOL=mcp__linear__CreateIssue
create_in() { jq -n --argjson cycle "$1" '{team: {key: "SH"}, title: "t", state: {type: "backlog"}, cycle: $cycle}'; }

stub_issue_counts 20:30 21:5 22:3
expect "CreateIssue: next cycle resolves to the first future cycle" "Cycle 20 is full: 30 issues" "$(run "$(create_in '{"type": "next"}')")"
expect "CreateIssue: cycle by id" "Cycle 20 is full: 30 issues" "$(run "$(create_in '{"id": "id-20"}')")"
expect "CreateIssue: cycle by date" "Cycle 20 is full: 30 issues" "$(run "$(create_in '{"date": "2026-12-25"}')")"
expect "CreateIssue: a date in cycle 22 sees the room in cycle 21" "Cycle 21 has room" "$(run "$(create_in '{"date": "2027-01-20"}')")"
expect "CreateIssue: a date in no cycle fails open" "" "$(run "$(create_in '{"date": "2030-01-01"}')")"
expect "CreateIssue: cycle with no match fails open" "" "$(run "$(create_in '{"id": "id-99"}')")"

stub_issue_counts 19:40 20:30
expect "CreateIssue: current cycle allowed when over capacity" "" "$(run "$(create_in '{"type": "current"}')")"
stub_issue_counts 20:18 21:5 22:3
expect "CreateIssue: a later cycle by id sees the earlier room" "Cycle 20 has room" "$(run "$(create_in '{"id": "id-22"}')")"
expect "CreateIssue: no cycle passes" "" "$(run '{"team": {"key": "SH"}, "title": "t"}')"

stub_issue_counts 20:30 21:5 22:3
: > "$STUB_LOG"
run "$(jq -n '{team: {id: "9e8d7c6b-5a49-4382-9172-6a5b4c3d2e1f"}, title: "t", cycle: {type: "next"}}')" > /dev/null
expect "CreateIssue: a team id is matched by id" '{"id":{"eq":"9e8d7c6b-5a49-4382-9172-6a5b4c3d2e1f"}}' "$(cat "$STUB_LOG")"
: > "$STUB_LOG"
run "$(create_in '{"type": "next"}')" > /dev/null
expect_absent "CreateIssue: a team key is not matched by id" '"id":{"eq"' "$(cat "$STUB_LOG")"

# Spike by label name or by label id.
stub_issue_counts 20:18 21:5 22:3
labelled() { jq -n --argjson labels "$1" '{team: {key: "SH"}, title: "t", cycle: {id: "id-22"}, labels: $labels}'; }
jq -n '{data: {issueLabels: {nodes: [{name: "Spike"}]}}}' > "$STUB_LABELS"
expect "CreateIssue: spike label by name skips the earlier-cycle check" "" "$(run "$(labelled '[{"name": "spike"}]')")"
expect "CreateIssue: spike label by id skips the earlier-cycle check" "" "$(run "$(labelled '[{"id": "5a8e37f2-5617-4aec-9d26-fdc9291d1c54"}]')")"
jq -n '{data: {issueLabels: {nodes: [{name: "tech > bug"}]}}}' > "$STUB_LABELS"
expect "CreateIssue: other label by id keeps the earlier-cycle check" "Cycle 20 has room" "$(run "$(labelled '[{"id": "5a8e37f2-5617-4aec-9d26-fdc9291d1c54"}]')")"
expect "CreateIssue: other label by name keeps the earlier-cycle check" "Cycle 20 has room" "$(run "$(labelled '[{"name": "tech > bug"}]')")"
jq -n '{errors: [{message: "no"}]}' > "$STUB_LABELS"
expect "CreateIssue: an unreadable label lookup keeps the earlier-cycle check" "Cycle 20 has room" "$(run "$(labelled '[{"id": "5a8e37f2-5617-4aec-9d26-fdc9291d1c54"}]')")"
expect "CreateIssue: an unreadable label lookup leaves a note on stderr" "could not read the labels" "$(cat "$workdir/stderr")"

# The project arrives as an id, so the no-cycle project is found through it.
osr='5e6f7a8b-9c0d-4e1f-8a3b-4c5d6e7f8091'
expect "CreateIssue: the Open Source Release project by id takes no cycle" "Open Source Release" "$(run "$(jq -n --arg project "$osr" '{team: {key: "SH"}, title: "t", project: {id: $project}, cycle: {type: "next"}}')")"
expect "CreateIssue: another project by id is checked as usual" "" "$(run "$(jq -n '{team: {key: "SH"}, title: "t", project: {id: "0f3c1d2e-5a6b-4c7d-8e9f-a0b1c2d3e4f5"}, cycle: {type: "next"}}')")"

# UpdateIssue is checked like a save_issue with an id.
TOOL=mcp__linear__UpdateIssue
stub_issue_counts 20:30 21:5
stub_existing_issue 20 "Pipeline"
expect "UpdateIssue: a save into the cycle the issue is already in is allowed" "" "$(run '{"id": "SH-9", "cycle": {"id": "id-20"}}')"
stub_existing_issue null "Pipeline"
expect "UpdateIssue: moving into a full cycle is denied" "Cycle 20 is full" "$(run '{"id": "SH-9", "cycle": {"type": "next"}}')"
stub_issue_counts 20:18 21:5 22:3
stub_existing_issue null "Pipeline" '["spike"]'
expect "UpdateIssue: spike label on the existing issue skips the check" "" "$(run '{"id": "SH-9", "cycle": {"id": "id-22"}}')"
stub_existing_issue null "Pipeline"
expect "UpdateIssue: a state-only update passes" "" "$(run '{"id": "SH-9", "state": {"type": "started"}}')"

# PostToolUse reports the running totals for the new tools.
stub_issue_counts 20:5 21:5 22:3
TOOL=mcp__linear__CreateIssue
expect "CreateIssue: post reports the running totals" "Cycle 20: 5 of 18.7" "$(run_post "$(create_in '{"type": "next"}')")"
TOOL=mcp__linear__UpdateIssue
expect "UpdateIssue: post reports the running totals" "Cycle 20: 5 of 18.7" "$(run_post '{"id": "SH-9", "cycle": {"id": "id-20"}}')"
# UpdateIssue names the issue as {issue: {id}} and changes labels by add and remove operations.
TOOL=mcp__linear__UpdateIssue
spike_id='5a8e37f2-5617-4aec-9d26-fdc9291d1c54'
jq -n '{data: {issueLabels: {nodes: [{name: "Spike"}]}}}' > "$STUB_LABELS"
stub_issue_counts 20:30 21:5
stub_existing_issue 21 "Pipeline"
expect "UpdateIssue: the issue nested under issue.id is read" "Cycle 20 is full" "$(run '{"issue": {"id": "SH-9"}, "cycle": {"type": "next"}}')"
stub_existing_issue 20 "Pipeline"
expect "UpdateIssue: the nested issue already in the cycle is allowed" "" "$(run '{"issue": {"id": "SH-9"}, "cycle": {"id": "id-20"}}')"
stub_issue_counts 20:18 21:5 22:3
stub_existing_issue null "Pipeline"
expect "UpdateIssue: a nested issue keeps the earlier-cycle check" "Cycle 20 has room" "$(run '{"issue": {"id": "SH-9"}, "cycle": {"id": "id-22"}}')"
expect "UpdateIssue: an add of a spike label by id skips the check" "" "$(run "$(jq -n --arg id "$spike_id" '{issue: {id: "SH-9"}, cycle: {id: "id-22"}, labels: [{type: "add", ids: [$id]}]}')")"
expect "UpdateIssue: an add of a spike label by name skips the check" "" "$(run '{"issue": {"id": "SH-9"}, "cycle": {"id": "id-22"}, "labels": [{"type": "add", "labels": [{"name": "Spike"}]}]}')"
expect "UpdateIssue: a remove of a spike label keeps the check" "Cycle 20 has room" "$(run '{"issue": {"id": "SH-9"}, "cycle": {"id": "id-22"}, "labels": [{"type": "remove", "labels": [{"name": "spike"}]}]}')"
expect "UpdateIssue: a remove by id does not look the label up" "Cycle 20 has room" "$(: > "$STUB_LOG"; run "$(jq -n --arg id "$spike_id" '{issue: {id: "SH-9"}, cycle: {id: "id-22"}, labels: [{type: "remove", ids: [$id]}]}')")"
expect_absent "UpdateIssue: a remove by id sends no label query" "LabelNamesById" "$(cat "$STUB_LOG")"

# A cycle the hook cannot read or resolve fails open with a note.
expect "UpdateIssue: a cycle in an unknown shape fails open" "" "$(run '{"issue": {"id": "SH-9"}, "cycle": {"slug": "x"}}')"
expect "UpdateIssue: a cycle in an unknown shape leaves a note on stderr" "allowing the save unchecked" "$(cat "$workdir/stderr")"
expect "UpdateIssue: a cycle type of previous fails open" "" "$(run '{"issue": {"id": "SH-9"}, "cycle": {"type": "previous"}}')"
expect "UpdateIssue: a cycle type of previous leaves a note on stderr" "no cycle matches" "$(cat "$workdir/stderr")"

# A project given by id is looked up once, and a failed lookup leaves a note.
TOOL=mcp__linear__CreateIssue
stub_issue_counts 20:23 21:5
stub_recent '[]'
: > "$STUB_LOG"
run "$(jq -n '{team: {key: "SH"}, title: "t", project: {id: "74ef042b-fe81-4445-9020-68721de2506b"}, cycle: {id: "id-20"}}')" > /dev/null
expect "CreateIssue: a project id is looked up once" "1" "$(grep -c ProjectByReference "$STUB_LOG")"
expect "CreateIssue: an unknown project id leaves a note on stderr" "could not resolve the project 6a7b8c9d-0e1f-4a2b-8c3d-4e5f6a7b8c9d" \
  "$(run "$(jq -n '{team: {key: "SH"}, title: "t", project: {id: "6a7b8c9d-0e1f-4a2b-8c3d-4e5f6a7b8c9d"}, cycle: {id: "id-20"}}')" > /dev/null; cat "$workdir/stderr")"

TOOL=mcp__linear__CreateComment
expect "an unrelated Linear tool passes" "" "$(run '{"team": {"key": "SH"}, "cycle": {"type": "next"}}')"

# BulkUpdateIssue lists issues as {id} objects and moves every one of them into one cycle.
TOOL=mcp__linear__BulkUpdateIssue
bulk_issue() { jq -n --arg id "$1" --argjson cycle "$2" --arg project "$3" --argjson labels "${4:-[]}" \
  '{id: $id, team: {key: "SH"}, cycle: (if $cycle == null then null else {number: $cycle} end),
    project: (if $project == "" then null else {name: $project} end), labels: {nodes: ($labels | map({name: .}))}}'; }

stub_bulk_issues() {
  local nodes='[]' node

  for node in "$@"; do nodes="$(jq -c --argjson node "$node" '. + [$node]' <<<"$nodes")"; done
  printf '%s\n' "$nodes" > "$STUB_BULK_ISSUES"
}

bulk_ids() { jq -n --args '$ARGS.positional | map({id: .})' "$@"; }
bulk_move() { jq -n --argjson issues "$(bulk_ids "${@:2}")" --arg cycle "$1" '{issues: $issues, cycle: $cycle}'; }
bulk_clear() { jq -n --argjson issues "$(bulk_ids "${@:2}")" --arg cycle "$1" '{issues: $issues, cycle: $cycle, project: null}'; }

stub_issue_counts 20:10 21:5 22:3
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)" "$(bulk_issue bulk-b 22 Core)"
: > "$STUB_LOG"
expect "BulkUpdateIssue: a batch into a cycle with room is allowed" "" "$(run "$(bulk_move 20 bulk-a bulk-b)")"
expect "BulkUpdateIssue: reads every listed issue id" '"variables":{"id":"bulk-a"' "$(cat "$STUB_LOG")"
expect "BulkUpdateIssue: reads the second listed issue id" '"variables":{"id":"bulk-b"' "$(cat "$STUB_LOG")"
expect_absent "BulkUpdateIssue: does not filter issues by id" 'filter: {id: {in:' "$(cat "$STUB_LOG")"

stub_issue_counts 20:30 21:5 22:3
stub_bulk_issues "$(bulk_issue bulk-a 22 Core)"
expect "BulkUpdateIssue: a batch into a later cycle passes when earlier cycles are full" "" "$(run "$(bulk_move 21 bulk-a)")"

stub_issue_counts 20:18 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 Core)" "$(bulk_issue bulk-b 21 Core)"
expect "BulkUpdateIssue: an issue already in the target cycle is not counted as a mover" "" "$(run "$(bulk_move 20 bulk-a bulk-b)")"

stub_issue_counts 20:25 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 Core)" "$(bulk_issue bulk-b 20 Core)"
expect "BulkUpdateIssue: all listed issues already in the target cycle pass a full cycle" "" "$(run "$(bulk_move 20 bulk-a bulk-b)")"

stub_issue_counts 20:18 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)" "$(bulk_issue bulk-b 22 Core)"
reason="$(run "$(bulk_move 20 bulk-a bulk-b)")"
expect "BulkUpdateIssue: a batch that overflows the target cycle is denied" \
  "Cycle 20 is full for this save: 18 issues against a capacity of 18.7, room for 1, and it moves 2 in." "$reason"
expect "BulkUpdateIssue: the overflow deny names saving one at a time with UpdateIssue" "UpdateIssue, which can take a swap" "$reason"
expect "BulkUpdateIssue: the overflow deny keeps the roll-forward advice" "Cycle 21 has room" "$reason"

stub_issue_counts 20:17 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)" "$(bulk_issue bulk-b 22 Core)"
expect "BulkUpdateIssue: a batch that exactly fills the room is allowed" "" "$(run "$(bulk_move 20 bulk-a bulk-b)")"

stub_issue_counts 20:19 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: one mover into a full cycle is denied" \
  "Cycle 20 is full for this save: 19 issues against a capacity of 18.7, room for 0, and it moves 1 in." "$(run "$(bulk_move 20 bulk-a)")"

stub_issue_counts 20:10 21:5 22:3
stub_bulk_issues "$(bulk_issue bulk-a 19 Core)"
expect "BulkUpdateIssue: an earlier cycle with room denies a later target" \
  "Cycle 20 has room (10 issues against a capacity of 18.7); file it there." "$(run "$(bulk_move 22 bulk-a)")"

stub_issue_counts 20:30 21:25 22:3
stub_bulk_issues "$(bulk_issue bulk-a 19 Core)"
expect "BulkUpdateIssue: a later target passes when every earlier cycle is full" "" "$(run "$(bulk_move 22 bulk-a)")"

stub_issue_counts 20:10 21:5 22:3
stub_bulk_issues "$(bulk_issue bulk-a 19 Core '["spike"]')"
expect "BulkUpdateIssue: a spike member skips the earlier-cycle check" "" "$(run "$(bulk_move 22 bulk-a)")"

stub_issue_counts 20:10 21:25 22:3
stub_bulk_issues "$(bulk_issue bulk-a 19 Core '["spike"]')" "$(bulk_issue bulk-b 19 Core)"
expect "BulkUpdateIssue: a mixed spike and non-spike batch keeps the earlier-cycle check" "Cycle 20 has room" \
  "$(run "$(bulk_move 22 bulk-a bulk-b)")"

stub_bulk_issues "$(bulk_issue bulk-a 19 Core)"
expect "BulkUpdateIssue: a spike label in the save skips the earlier-cycle check" "" \
  "$(run "$(jq -n --argjson issues "$(bulk_ids bulk-a)" '{issues: $issues, cycle: "22", labels: ["Spike"]}')")"
expect "BulkUpdateIssue: another label in the save keeps the earlier-cycle check" "Cycle 20 has room" \
  "$(run "$(jq -n --argjson issues "$(bulk_ids bulk-a)" '{issues: $issues, cycle: "22", labels: ["Bug"]}')")"

stub_issue_counts 20:10:6 21:25 22:3
stub_bulk_issues "$(bulk_issue bulk-a 19 "")"
expect "BulkUpdateIssue: a no-project mover skips an earlier cycle at its no-project cap" "" "$(run "$(bulk_move 22 bulk-a)")"

stub_issue_counts 20:10:6 21:10:0 22:3
stub_bulk_issues "$(bulk_issue bulk-a 19 "")"
expect "BulkUpdateIssue: an earlier cycle at its no-project cap is skipped for the next with room" \
  "Cycle 21 has room (10 issues" "$(run "$(bulk_move 22 bulk-a)")"

stub_issue_counts 20:10:6 21:25 22:3
stub_bulk_issues "$(bulk_issue bulk-a 19 Core)"
expect "BulkUpdateIssue: a project mover still sees an earlier cycle at its no-project cap" \
  "Cycle 20 has room (10 issues" "$(run "$(bulk_move 22 bulk-a)")"

stub_issue_counts 20:10 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 "Open Source Release")"
expect "BulkUpdateIssue: an Open Source Release member is denied a cycle" "Open Source Release" "$(run "$(bulk_move 20 bulk-a)")"

stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: setting the Open Source Release project denies the batch" "Open Source Release" \
  "$(run "$(jq -n --argjson issues "$(bulk_ids bulk-a)" '{issues: $issues, cycle: "20", project: "Open Source Release"}')")"

osr='5e6f7a8b-9c0d-4e1f-8a3b-4c5d6e7f8091'
expect "BulkUpdateIssue: the Open Source Release project by id denies the batch" "Open Source Release" \
  "$(run "$(jq -n --argjson issues "$(bulk_ids bulk-a)" --arg project "$osr" '{issues: $issues, cycle: "20", project: {id: $project}}')")"

stub_issue_counts 20:10:5 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 "Open Source Release")"
expect "BulkUpdateIssue: clearing Open Source Release lets a mover into a cycle" "" "$(run "$(bulk_clear 20 bulk-a)")"

stub_issue_counts 20:10:5 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: clearing a mover's project counts as no-project under the cap" "" "$(run "$(bulk_clear 20 bulk-a)")"

stub_issue_counts 20:10:6 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: clearing a mover's project is denied at the no-project cap" "no-project cap" \
  "$(run "$(bulk_clear 20 bulk-a)")"
expect "BulkUpdateIssue: a mover keeping its project ignores the no-project cap" "" "$(run "$(bulk_move 20 bulk-a)")"

stub_bulk_issues "$(bulk_issue bulk-a 21 "")"
expect "BulkUpdateIssue: the save's project turns a no-project mover into a project issue" "" \
  "$(run "$(jq -n --argjson issues "$(bulk_ids bulk-a)" '{issues: $issues, cycle: "20", project: "Core"}')")"

stub_issue_counts 20:10:5 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 Core)"
expect "BulkUpdateIssue: clearing a project on an issue already in the cycle fits under the cap" "" \
  "$(run "$(bulk_clear 20 bulk-a)")"

stub_issue_counts 20:10:6 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 Core)"
expect "BulkUpdateIssue: clearing a project on an issue already in the cycle is denied at the cap" "no-project cap" \
  "$(run "$(bulk_clear 20 bulk-a)")"

stub_issue_counts 20:25 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 Core)"
expect "BulkUpdateIssue: clearing a project in a full cycle fits under the cap" "" "$(run "$(bulk_clear 20 bulk-a)")"

stub_issue_counts 20:10:6 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 "")"
expect "BulkUpdateIssue: a no-project issue staying in its cycle is not counted again" "" \
  "$(run "$(bulk_clear 20 bulk-a)")"

stub_issue_counts 20:10:5 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)" "$(bulk_issue bulk-b 20 Core)"
expect "BulkUpdateIssue: movers and staying issues cleared together count toward the cap" "no-project cap" \
  "$(run "$(bulk_clear 20 bulk-a bulk-b)")"

stub_issue_counts 20:30 21:5
expect "BulkUpdateIssue: missing issues input fails open" "" "$(run '{"cycle": "20"}')"
expect "BulkUpdateIssue: missing issues input leaves a note on stderr" "lists no issues this hook can read" \
  "$(cat "$workdir/stderr")"
expect "BulkUpdateIssue: a non-list issues input fails open" "" "$(run '{"issues": "bulk-a", "cycle": "20"}')"
expect "BulkUpdateIssue: a non-list issues input leaves a note on stderr" "lists no issues this hook can read" \
  "$(cat "$workdir/stderr")"
expect "BulkUpdateIssue: an empty issues list passes" "" "$(run '{"issues": [], "cycle": "20"}')"
expect "BulkUpdateIssue: an entry with no id fails open" "" "$(run '{"issues": [{"title": "t"}], "cycle": "20"}')"
expect "BulkUpdateIssue: an entry with no id leaves a note on stderr" "lists an issue this hook cannot read" \
  "$(cat "$workdir/stderr")"

stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: a batch with one unreadable entry fails open" "" \
  "$(run '{"issues": [{"id": "bulk-a"}, {"title": "t"}], "cycle": "20"}')"
expect "BulkUpdateIssue: an unreadable entry leaves a note on stderr" "lists an issue this hook cannot read" \
  "$(cat "$workdir/stderr")"
expect "BulkUpdateIssue: a non-object issues entry fails open" "" \
  "$(run '{"issues": [{"id": "bulk-a"}, "bulk-b"], "cycle": "20"}')"
expect "BulkUpdateIssue: a non-object issues entry leaves a note on stderr" "lists an issue this hook cannot read" \
  "$(cat "$workdir/stderr")"

stub_issue_counts 20:10 21:5
stub_bulk_issues "$(bulk_issue 123 21 Core)"
expect "BulkUpdateIssue: a numeric issue id is read as text" "" \
  "$(run '{"issues": [{"id": 123}], "cycle": "20"}')"

stub_issue_counts 20:30 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: a mover into a full cycle is denied" "Cycle 20 is full for this save" \
  "$(run "$(bulk_move 20 bulk-a)")"
expect "BulkUpdateIssue: a case variant of the tool name passes" "" \
  "$(jq -n '{hook_event_name: "PreToolUse", tool_name: "mcp__linear__bulkupdateissue", tool_input: {issues: [{id: "bulk-a"}], cycle: "20"}}' \
    | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty')"

stub_issue_counts 20:19 21:10:6 22:25
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)" "$(bulk_issue bulk-b 21 "")"
reason="$(run "$(bulk_move 20 bulk-a bulk-b)")"
expect "BulkUpdateIssue: a mixed batch rolls forward past a later cycle at its no-project cap" "Vault" "$reason"
expect_absent "BulkUpdateIssue: a mixed batch does not name a later cycle at its no-project cap" "Cycle 21 has room" "$reason"

stub_issue_counts 20:18 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: a repeated issue id is counted once" "" "$(run "$(bulk_move 20 bulk-a bulk-a)")"

stub_issue_counts 20:10:5 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 "")"
expect "BulkUpdateIssue: a repeated no-project issue id counts once toward the no-project cap" "" \
  "$(run "$(bulk_move 20 bulk-a bulk-a)")"

stub_issue_counts 20:19 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core | jq '.id = "6a7b8c9d-0e1f-4a2b-8c3d-4e5f6a7b8c9d" | .identifier = "SH-9"')"
expect "BulkUpdateIssue: an identifier input matches a returned identifier" "moves 1 in" "$(run "$(bulk_move 20 SH-9)")"
expect "BulkUpdateIssue: an identifier input matches a returned identifier ignoring case" "moves 1 in" \
  "$(run "$(bulk_move 20 sh-9)")"

stub_issue_counts 20:18 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core | jq '.id = "6a7b8c9d-0e1f-4a2b-8c3d-4e5f6a7b8c9d" | .identifier = "SH-9"')"
expect "BulkUpdateIssue: a canonical id and its identifier count as one issue" "" \
  "$(run "$(bulk_move 20 6a7b8c9d-0e1f-4a2b-8c3d-4e5f6a7b8c9d SH-9)")"

stub_issue_counts 20:18 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
expect "BulkUpdateIssue: a case variant repeated id is counted once" "" "$(run "$(bulk_move 20 bulk-a BULK-A)")"

stub_issue_counts 20:19 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core | jq '.state = {name: "Duplicate", type: "canceled"}')"
expect "BulkUpdateIssue: an excluded-state mover is not counted" "" "$(run "$(bulk_move 20 bulk-a)")"

stub_issue_counts 20:10:6 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 "" | jq '.state = {name: "Retired", type: "unstarted"}')"
expect "BulkUpdateIssue: an excluded-state no-project mover is not counted" "" "$(run "$(bulk_move 20 bulk-a)")"

stub_issue_counts 20:10:6 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 Core | jq '.state = {name: "Canceled", type: "canceled"}')"
expect "BulkUpdateIssue: clearing a project on a staying excluded-state issue is ignored" "" \
  "$(run "$(bulk_clear 20 bulk-a)")"

stub_issue_counts 19:40 20:5
stub_bulk_issues "$(bulk_issue bulk-a 20 Core)"
expect "BulkUpdateIssue: a batch into the current cycle is allowed" "" "$(run "$(bulk_move 19 bulk-a)")"

stub_issue_counts 20:10:6 21:5
stub_bulk_issues "$(bulk_issue bulk-a 20 "")" "$(bulk_issue bulk-b 21 Core)"
expect "BulkUpdateIssue: setting a project on a staying no-project issue fits a cycle at its cap" "" \
  "$(run "$(jq -n --argjson issues "$(bulk_ids bulk-a bulk-b)" '{issues: $issues, cycle: "20", project: "Core"}')")"

stub_issue_counts 20:18 21:5
stub_bulk_issues "$(bulk_issue bulk-a 21 Core)"
export STUB_FAIL=1
reason="$(run "$(bulk_move 20 bulk-a)")"
unset STUB_FAIL
expect "BulkUpdateIssue: API failure fails open" "" "$reason"
expect "BulkUpdateIssue: API failure leaves a note on stderr" "could not read the issues of the save" \
  "$(cat "$workdir/stderr")"

reason="$(LINEAR_API_KEY='' run "$(bulk_move 20 bulk-a)")"
expect "BulkUpdateIssue: missing API key fails open" "" "$reason"
expect "BulkUpdateIssue: missing API key leaves a note on stderr" "LINEAR_API_KEY is not set" "$(cat "$workdir/stderr")"

stub_bulk_issues "$(bulk_issue bulk-b 21 Core)"
reason="$(run "$(bulk_move 20 bulk-a)")"
expect "BulkUpdateIssue: an issue Linear does not return fails open" "" "$reason"
expect "BulkUpdateIssue: an unreadable issue leaves a note on stderr" "could not read issue bulk-a" \
  "$(cat "$workdir/stderr")"

jq -n '{}' > "$STUB_BULK_ISSUES"
expect "BulkUpdateIssue: a response missing the issue fails open" "" "$(run "$(bulk_move 20 bulk-a)")"
expect "BulkUpdateIssue: a malformed response leaves a note on stderr" "could not read the issues of the save" \
  "$(cat "$workdir/stderr")"

stub_bulk_issues "$(bulk_issue bulk-a 21 Core | jq '.team = null')"
expect "BulkUpdateIssue: a save with no team fails open" "" "$(run "$(bulk_move 20 bulk-a)")"
expect "BulkUpdateIssue: no team leaves a note on stderr" "the save names no team" "$(cat "$workdir/stderr")"

stub_issue_counts 19:5 20:17 21:5 22:19
stub_bulk_issues "$(bulk_issue bulk-a 20 Core)"
expect "BulkUpdateIssue: post reports the running totals" "Cycle 20: 17 of 18.7, room for 2" \
  "$(run_post "$(bulk_move 20 bulk-a)")"
expect "BulkUpdateIssue: post stays silent with no cycle set" "" \
  "$(run_post '{"issues": [{"id": "bulk-a"}], "state": {"type": "started"}}')"
export STUB_FAIL=1
post="$(run_post "$(bulk_move 20 bulk-a)")"
unset STUB_FAIL
expect "BulkUpdateIssue: post fails open on an API failure" "" "$post"

# Cycle 19 spans 13 days, so with 2 left it holds 2/13 of 18.67 = 2.9 and a no-project cap of 1.
TOOL=mcp__linear__save_issue
stub_issue_counts 19:5 20:5 21:5
part_way="2026-12-18T00:00:00+00:00"
post="$(CYCLE_CAPACITY_NOW="$part_way" run_post "$(new_issue 20)")"
expect "current cycle part-way through scales its capacity" "Cycle 19: 5 of 2.9, room for 0, no project 0 of 1" "$post"
expect "an upcoming cycle keeps its full capacity" "Cycle 20: 5 of 18.7, room for 14, no project 0 of 6" "$post"
expect "the last upcoming cycle keeps its full capacity" "Cycle 21: 5 of 18.7, room for 14, no project 0 of 6" "$post"
expect_absent "the current cycle is never refilled" "Cycle 19 has room" "$post"
stub_issue_counts 19:1 20:5 21:5
expect "current cycle with time left shows its remaining room" "Cycle 19: 1 of 2.9, room for 2" \
  "$(CYCLE_CAPACITY_NOW="$part_way" run_post "$(new_issue 20)")"
stub_issue_counts 19:5 20:5 21:5
expect "a cycle at its start keeps its full capacity" "Cycle 19: 5 of 18.7, room for 14" "$(run_post "$(new_issue 20)")"
expect "a cycle past its end has no capacity left" "Cycle 19: 5 of 0, room for 0, no project 0 of 0" \
  "$(CYCLE_CAPACITY_NOW="2026-12-25T00:00:00+00:00" run_post "$(new_issue 20)")"

# A cycle whose end is not after its start has no length to scale by, so it keeps its full capacity.
jq '.data.teams.nodes[0].cycles.nodes |= map(if .number == 19 then .endsAt = .startsAt else . end)' "$STUB_CYCLES" > "$workdir/inverted.json"
cp "$STUB_CYCLES" "$workdir/cycles-kept.json"
mv "$workdir/inverted.json" "$STUB_CYCLES"
expect "a zero-length current cycle keeps its full capacity" "Cycle 19: 5 of 18.7, room for 14" \
  "$(CYCLE_CAPACITY_NOW="$part_way" run_post "$(new_issue 20)")"
jq '.data.teams.nodes[0].cycles.nodes |= map(if .number == 19 then .endsAt = "2026-12-01T00:00:00.000Z" else . end)' "$STUB_CYCLES" > "$workdir/inverted.json"
mv "$workdir/inverted.json" "$STUB_CYCLES"
expect "an inverted current cycle keeps its full capacity" "Cycle 19: 5 of 18.7, room for 14" \
  "$(CYCLE_CAPACITY_NOW="$part_way" run_post "$(new_issue 20)")"
mv "$workdir/cycles-kept.json" "$STUB_CYCLES"

echo "cycle-capacity: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
