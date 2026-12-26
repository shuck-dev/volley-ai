#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/issue-move-gate.py"
passed=0
failed=0

decide() {
  local output

  if output="$(printf '%s' "$1" | "$hook")" && grep -q '"ask"' <<<"$output"; then
    echo ask
  else
    echo pass
  fi
}

expect() {
  local want="$1" label="$2" input="$3"
  local got
  got="$(decide "$input")"

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

update_call() {
  printf '{"tool_name":"mcp__linear__UpdateIssue","tool_input":%s}' "$1"
}

expect pass "gate passes state move" "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"started"}}')"
expect pass "gate passes cycle move" "$(update_call '{"issue":{"id":"VOL-1"},"cycle":{"type":"next"}}')"
expect pass "gate passes state and cycle move" "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"completed"},"cycle":null}')"
expect ask "gate asks about priority change" "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"started"},"priority":2}')"
expect ask "gate asks about description change" "$(update_call '{"issue":{"id":"VOL-1"},"description":"x"}')"
expect ask "gate asks about issue update when key is unknown" "$(update_call '{"issue":{"id":"VOL-1"},"flavor":"x"}')"
expect ask "gate asks about issue update when issue is missing" "$(update_call '{"state":{"type":"started"}}')"
expect ask "gate asks about issue update when input is empty" "$(update_call '{}')"
expect ask "gate asks about issue update when tool input is not object" "$(update_call '"x"')"
expect ask "gate asks about hook input when JSON is bad" 'not json'
expect ask "gate asks about hook input when stdin is empty" ''
expect pass "gate passes call to another tool" '{"tool_name":"mcp__linear__CreateIssue","tool_input":{"title":"x"}}'
expect pass "gate passes call to case variant of UpdateIssue" '{"tool_name":"mcp__linear__updateissue","tool_input":{"title":"x"}}'

move_output="$(printf '%s' "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"started"}}')" | "$hook")"

if [ "$move_output" = "{}" ]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (gate returns empty object when update is state move): got $move_output"
fi

reason="$(printf '%s' "$(update_call '{"issue":{"id":"VOL-1"},"title":"x"}')" | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"

if [ "$reason" = "This issue update changes more than its status or cycle, so it needs Josh's yes." ]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (gate says in ask reason that update changes more than status or cycle): got $reason"
fi

echo "issue-move-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
