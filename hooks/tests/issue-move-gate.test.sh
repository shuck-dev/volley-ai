#!/usr/bin/env bash
# The issue move gate, with the Linear API stubbed by a fake curl on the PATH.
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/issue-move-gate.py"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
passed=0
failed=0

# The fake curl logs its arguments and answers by the query it is sent.
cat > "$workdir/curl" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$STUB_LOG"
[ -z "${STUB_FAIL:-}" ] || exit 28
[ -z "${STUB_HANG:-}" ] || exec sleep 10
id="$(jq -r '.variables.id' <<<"${*: -1}")"
case "$*" in
  *StateById*)
    name=Challenged
    [ "$id" = "$DISPATCHED_ID" ] && name=Dispatched
    jq -n --arg name "$name" '{data: {workflowState: {name: $name}}}' ;;
  *IssueAssignee*)
    case "$id" in
      VOL-FREE) echo '{"data":{"issue":{"assignee":null}}}' ;;
      VOL-TAKEN) echo '{"data":{"issue":{"assignee":{"id":"someone"}}}}' ;;
      *) echo '{"errors":[{"message":"not found"}]}' ;;
    esac ;;
esac
STUB
chmod +x "$workdir/curl"

export PATH="$workdir:$PATH"
export LINEAR_API_KEY="test-key"
export STUB_LOG="$workdir/requests.log"
export DISPATCHED_ID="11111111-2222-4333-8444-555555555555"
other_state_id="66666666-7777-4888-8999-aaaaaaaaaaaa"
josh='{"id":"19ea3ec5-a428-44f7-b085-a10fd3dd2cef"}'
dispatched='{"name":"Dispatched"}'
unset STUB_FAIL

decide() {
  local output
  output="$(printf '%s' "$1" | "$hook" 2>/dev/null)"

  case "$(jq -r '.hookSpecificOutput.permissionDecision // empty' <<<"$output")" in
    ask) echo ask ;;
    deny) echo deny ;;
    *) [ "$output" = "{}" ] && echo pass || echo "broken output [$output]" ;;
  esac
}

check() {
  local label="$1" want="$2" got="$3"

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted [$want], got [$got]"
  fi
}

expect() {
  local want="$1" label="$2" input="$3"
  check "$label" "$want" "$(decide "$input")"
}

tool_call() {
  printf '{"tool_name":"mcp__linear__%s","tool_input":%s}' "$1" "$2"
}

update_call() {
  tool_call UpdateIssue "$1"
}

# An UpdateIssue that moves the issue to the given state, with any extra fields.
move_call() {
  update_call "{\"issue\":{\"id\":\"$1\"},\"state\":$2${3:+,$3}}"
}

bulk_call() {
  tool_call BulkUpdateIssue "{\"issues\":[$1],\"state\":$dispatched}"
}

expect pass "gate passes state move" "$(update_call '{"issue":{"id":"VOL-TAKEN"},"state":{"type":"started"}}')"
expect pass "gate passes cycle move" "$(update_call '{"issue":{"id":"VOL-FREE"},"cycle":{"type":"next"}}')"
expect pass "gate passes state and cycle move" "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"completed"},"cycle":null}')"
expect ask "gate asks about priority change" "$(update_call '{"issue":{"id":"VOL-TAKEN"},"state":{"type":"started"},"priority":2}')"
expect ask "gate asks about description change" "$(update_call '{"issue":{"id":"VOL-1"},"description":"x"}')"
expect ask "gate asks about issue update when key is unknown" "$(update_call '{"issue":{"id":"VOL-1"},"flavor":"x"}')"
expect ask "gate asks about issue update when issue is missing" "$(update_call '{"state":{"type":"started"}}')"
expect ask "gate asks about issue update when input is empty" "$(update_call '{}')"
expect ask "gate asks about issue update when tool input is not object" "$(update_call '"x"')"
expect ask "gate asks about hook input when JSON is bad" 'not json'
expect ask "gate asks about hook input when stdin is empty" ''
expect pass "gate passes call to another tool" '{"tool_name":"mcp__linear__CreateIssue","tool_input":{"title":"x"}}'
expect pass "gate passes call to case variant of UpdateIssue" '{"tool_name":"mcp__linear__updateissue","tool_input":{"title":"x"}}'

expect pass "gate passes move with Josh as assignee" \
  "$(move_call VOL-FREE "$dispatched" "\"cycle\":{\"type\":\"current\"},\"assignee\":$josh")"
expect ask "gate asks about another assignee" "$(move_call VOL-FREE "$dispatched" '"assignee":{"id":"someone"}')"
expect ask "gate asks about null assignee outside Dispatched" \
  "$(move_call VOL-TAKEN '{"name":"Challenged"}' '"assignee":null')"
expect deny "gate denies Dispatched move with null assignee on assigned issue" \
  "$(move_call VOL-TAKEN "$dispatched" '"assignee":null')"
expect deny "gate denies save_issue move to Dispatched with null assignee" \
  "$(tool_call save_issue '{"id":"VOL-TAKEN","state":"Dispatched","assignee":null}')"
expect deny "gate denies bulk move to Dispatched with null assignee" \
  "$(tool_call BulkUpdateIssue "{\"issues\":[{\"id\":\"VOL-TAKEN\"}],\"state\":$dispatched,\"assignee\":null}")"
expect ask "gate asks about priority change when Josh is assignee" \
  "$(move_call VOL-FREE "$dispatched" "\"priority\":2,\"assignee\":$josh")"

expect deny "gate denies Dispatched name on unassigned issue" "$(move_call VOL-FREE "$dispatched")"
expect deny "gate denies Dispatched name in other case" "$(move_call VOL-FREE '{"name":"dispatched"}')"
expect deny "gate denies started type on unassigned issue" "$(move_call VOL-FREE '{"type":"started"}')"
expect deny "gate denies Dispatched id on unassigned issue" "$(move_call VOL-FREE "{\"id\":\"$DISPATCHED_ID\"}")"
expect deny "gate denies unassigned Dispatched move when title also changes" \
  "$(move_call VOL-FREE "$dispatched" '"title":"x"')"
expect pass "gate passes Dispatched name on assigned issue" "$(move_call VOL-TAKEN "$dispatched")"
expect pass "gate passes started type on assigned issue" "$(move_call VOL-TAKEN '{"type":"started"}')"
expect pass "gate passes Dispatched id on assigned issue" "$(move_call VOL-TAKEN "{\"id\":\"$DISPATCHED_ID\"}")"
expect pass "gate passes other state id on unassigned issue" "$(move_call VOL-FREE "{\"id\":\"$other_state_id\"}")"
expect pass "gate passes other state name on unassigned issue" "$(move_call VOL-FREE '{"name":"Challenged"}')"

expect deny "gate denies save_issue move to Dispatched on unassigned issue" \
  "$(tool_call save_issue '{"id":"VOL-FREE","state":"Dispatched"}')"
expect pass "gate passes save_issue move to Dispatched with assignee" \
  "$(tool_call save_issue '{"id":"VOL-FREE","state":"Dispatched","assignee":"me"}')"
expect deny "gate denies bulk move to Dispatched when one issue is unassigned" \
  "$(bulk_call '{"id":"VOL-TAKEN"},{"id":"VOL-FREE"}')"
expect pass "gate passes bulk move to Dispatched when every issue is assigned" "$(bulk_call '{"id":"VOL-TAKEN"}')"

expect pass "gate passes Dispatched move when issue lookup fails" "$(move_call VOL-GONE "$dispatched")"
export STUB_FAIL=1
expect pass "gate passes unassigned Dispatched move when Linear times out" "$(move_call VOL-FREE "$dispatched")"
expect pass "gate passes Dispatched id move when Linear times out" \
  "$(move_call VOL-FREE "{\"id\":\"$DISPATCHED_ID\"}")"
expect ask "gate asks about title change when Linear times out" "$(move_call VOL-FREE "$dispatched" '"title":"x"')"
unset STUB_FAIL

: > "$STUB_LOG"
expect pass "gate passes bulk move to Dispatched when first lookup fails" \
  "$(bulk_call '{"id":"VOL-GONE"},{"id":"VOL-FREE"}')"
check "gate stops looking up after first failed lookup" 1 "$(grep -c IssueAssignee "$STUB_LOG")"

# Prints how often the API key shows in the hook's stdout and stderr.
key_mentions() {
  move_call VOL-FREE "$dispatched" | "$hook" 2>&1 | grep -c "$LINEAR_API_KEY"
}

check "gate keeps API key out of output when lookup fails" 0 "$(STUB_FAIL=1 key_mentions)"
check "gate keeps API key out of output when lookup times out" 0 "$(STUB_HANG=1 key_mentions)"

: > "$STUB_LOG"
decide "$(update_call '{"issue":{"id":"VOL-FREE"},"cycle":{"type":"next"}}')" >/dev/null
check "gate reads nothing from Linear when update is cycle move" "" "$(cat "$STUB_LOG")"
decide "$(move_call VOL-FREE "$dispatched")" >/dev/null
check "gate limits lookup to 3 seconds" 1 "$(grep -c -- ' -m 3 ' "$STUB_LOG")"

move_output="$(move_call VOL-TAKEN "$dispatched" | "$hook")"
check "gate returns empty object when update is state move" "{}" "$move_output"

ask_reason="$(update_call '{"issue":{"id":"VOL-1"},"title":"x"}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
check "gate says in ask reason that update changes more than status, cycle or Josh as assignee" \
  "This issue update changes more than its status, its cycle or Josh as its assignee, so it needs his yes." "$ask_reason"

deny_reason="$(move_call VOL-FREE "$dispatched" | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
check "gate gives assignee field in deny reason" \
  'A move to Dispatched needs an assignee. Add this field to the call and retry: assignee: {"id": "19ea3ec5-a428-44f7-b085-a10fd3dd2cef"}' \
  "$deny_reason"

echo "issue-move-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
