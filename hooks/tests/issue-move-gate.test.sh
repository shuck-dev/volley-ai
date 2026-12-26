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

expect pass "state move" "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"started"}}')"
expect pass "cycle move" "$(update_call '{"issue":{"id":"VOL-1"},"cycle":{"type":"next"}}')"
expect pass "state and cycle move" "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"completed"},"cycle":null}')"
expect ask "priority change" "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"started"},"priority":2}')"
expect ask "description change" "$(update_call '{"issue":{"id":"VOL-1"},"description":"x"}')"
expect ask "unknown key" "$(update_call '{"issue":{"id":"VOL-1"},"flavor":"x"}')"
expect ask "no issue" "$(update_call '{"state":{"type":"started"}}')"
expect ask "empty input" "$(update_call '{}')"
expect ask "tool input not an object" "$(update_call '"x"')"
expect ask "bad JSON" 'not json'
expect ask "empty stdin" ''
expect pass "another tool" '{"tool_name":"mcp__linear__CreateIssue","tool_input":{"title":"x"}}'
expect pass "a case variant is another tool" '{"tool_name":"mcp__linear__updateissue","tool_input":{"title":"x"}}'

move_output="$(printf '%s' "$(update_call '{"issue":{"id":"VOL-1"},"state":{"type":"started"}}')" | "$hook")"

if [ "$move_output" = "{}" ]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (move output): got $move_output"
fi

reason="$(printf '%s' "$(update_call '{"issue":{"id":"VOL-1"},"title":"x"}')" | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"

if [ "$reason" = "This issue update changes more than its status or cycle, so it needs Josh's yes." ]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (ask reason): got $reason"
fi

echo "issue-move-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
