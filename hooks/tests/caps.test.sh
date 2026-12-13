#!/usr/bin/env bash
# The save_issue body cap, before the call and after it (a patch has no full body to pre-check).
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/caps.sh"
passed=0
failed=0

long="$(printf 'x%.0s' $(seq 1 630))"
short="short body"

# Prints the deny or block reason, or nothing when the hook passes the call.
run() {
  "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason // .reason // empty' 2>/dev/null
}

pre() {
  jq -n --argjson input "$1" '{hook_event_name: "PreToolUse", tool_name: "mcp__linear__save_issue", tool_input: $input}'
}

post() {
  jq -n --argjson input "$1" --argjson response "$2" \
    '{hook_event_name: "PostToolUse", tool_name: "mcp__linear__save_issue", tool_input: $input, tool_response: $response}'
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

patch='{"id": "SH-1", "patch": "replace a line"}'
as_text() { jq -n --arg description "$1" '[{type: "text", text: ({id: "SH-1", description: $description, project: {description: "p"}} | tojson)}]'; }
as_object() { jq -n --arg description "$1" '{id: "SH-1", description: $description}'; }

expect "pre: long description denied" "the cap is 600" "$(pre "$(jq -n --arg description "$long" '{description: $description}')" | run)"
expect "pre: short description passes" "" "$(pre "$(jq -n --arg description "$short" '{description: $description}')" | run)"
expect "post: patch over the cap, text response" "now 630 chars" "$(post "$patch" "$(as_text "$long")" | run)"
expect "post: patch over the cap, object response" "now 630 chars" "$(post "$patch" "$(as_object "$long")" | run)"
expect "post: block says to cut back with a full save" "full description" "$(post "$patch" "$(as_text "$long")" | run)"
expect "post: patch under the cap passes" "" "$(post "$patch" "$(as_text "$short")" | run)"
expect "post: state-only save passes" "" "$(post '{"id": "SH-1", "state": "Done"}' "$(as_text "$long")" | run)"
expect "post: unparseable response passes" "" "$(post "$patch" '"saved"' | run)"
expect "post: other tool passes" "" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_input: {}, tool_response: {}}' | run)"

echo "caps: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
