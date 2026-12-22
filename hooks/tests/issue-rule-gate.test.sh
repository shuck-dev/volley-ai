#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/issue-rule-gate.sh"
rule_file="/home/josh/gamedev/volley-ai/trunk_dev_cycle/feedback_when_work_earns_an_issue.md"
export VOLLEY_ISSUE_RULE_STAMP_DIRECTORY
VOLLEY_ISSUE_RULE_STAMP_DIRECTORY="$(mktemp -d)"
passed=0
failed=0

decide() {
  local output
  output="$(printf '%s' "$1" | "$hook")"

  if grep -q '"deny"' <<<"$output"; then
    echo deny
  else
    echo allow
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

create_call() {
  jq -n --arg agent "$1" \
    '{tool_name: "mcp__linear__save_issue", session_id: "s1", agent_id: $agent, tool_input: {team: "Volley", title: "A sweep"}}'
}

update_call() {
  jq -n --arg issue_id "$1" \
    '{tool_name: "mcp__linear__save_issue", session_id: "s1", tool_input: {id: $issue_id, state: "Done"}}'
}

read_call() {
  jq -n --arg path "$1" --arg agent "$2" \
    '{tool_name: "Read", session_id: "s1", agent_id: $agent, tool_input: {file_path: $path}}'
}

# CreateIssue is always a create, and UpdateIssue never is.
new_create_call() {
  jq -n --arg agent "$1" \
    '{tool_name: "mcp__linear__CreateIssue", session_id: "s1", agent_id: $agent, tool_input: {team: {key: "SH"}, title: "A sweep", state: {type: "backlog"}}}'
}

new_update_call() {
  jq -n '{tool_name: "mcp__linear__UpdateIssue", session_id: "s1", tool_input: {id: "SH-1", state: {type: "started"}}}'
}

expect deny "CreateIssue with no read" "$(new_create_call n1)"
expect deny "CreateIssue with an id key is still a create" '{"tool_name":"mcp__linear__CreateIssue","session_id":"s1","tool_input":{"id":"SH-1","title":"x"}}'
expect allow "UpdateIssue passes with no read" "$(new_update_call)"
expect allow "UpdateIssue with no id passes" '{"tool_name":"mcp__linear__UpdateIssue","session_id":"s1","tool_input":{"title":"x"}}'
expect allow "reading the rule node for n1" "$(read_call "$rule_file" n1)"
expect allow "CreateIssue after the rule read" "$(new_create_call n1)"
expect deny "CreateIssue by another agent needs its own read" "$(new_create_call n2)"
expect allow "a comment tool with a create-shaped name passes" '{"tool_name":"mcp__linear__CreateComment","session_id":"s1","tool_input":{"body":"x"}}'
expect allow "a case variant of CreateIssue is another tool and passes" '{"tool_name":"mcp__linear__createissue","session_id":"s1","tool_input":{"title":"x"}}'

expect deny "create with no read" "$(create_call a1)"
expect allow "update passes with no read" "$(update_call VOL-1)"
expect deny "create with a null id" '{"tool_name":"mcp__linear__save_issue","session_id":"s1","tool_input":{"id":null,"title":"x"}}'
expect deny "create with an empty id" '{"tool_name":"mcp__linear__save_issue","session_id":"s1","tool_input":{"id":"","title":"x"}}'
expect allow "other linear tool passes" '{"tool_name":"mcp__linear__save_comment","session_id":"s1","tool_input":{"issueId":"VOL-1","body":"x"}}'
expect allow "unparsable input passes" 'not json'

expect allow "reading another file does not stamp" "$(read_call /home/josh/gamedev/volley-ai/trunk_dev_cycle/feedback_other.md a1)"
expect deny "create still denied after another read" "$(create_call a1)"

expect allow "reading the rule node" "$(read_call "$rule_file" a1)"
expect allow "create after the rule read" "$(create_call a1)"
expect deny "another agent needs its own read" "$(create_call a2)"

main_create='{"tool_name":"mcp__linear__save_issue","session_id":"s1","tool_input":{"title":"x"}}'
expect deny "main agent has its own stamp" "$main_create"

touch -d '90 minutes ago' "$VOLLEY_ISSUE_RULE_STAMP_DIRECTORY/s1.a1.stamp"
expect deny "create with a stale stamp" "$(create_call a1)"

expect allow "reading the rule node as a4" "$(read_call "$rule_file" a4)"
touch -d '30 minutes ago' "$VOLLEY_ISSUE_RULE_STAMP_DIRECTORY/s1.a4.stamp"
expect allow "create with a 30 minute old stamp" "$(create_call a4)"

other_session_create='{"tool_name":"mcp__linear__save_issue","session_id":"s2","agent_id":"a4","tool_input":{"title":"x"}}'
expect deny "another session needs its own read" "$other_session_create"

reason="$(printf '%s' "$(create_call a3)" | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"

if [[ "$reason" == *"$rule_file"* ]]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (deny reason): missing the file to read"
fi

if [[ "$reason" == *"Josh's say-so still files the issue"* ]]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (deny reason): missing that Josh's say-so files the issue"
fi

rm -rf "$VOLLEY_ISSUE_RULE_STAMP_DIRECTORY"
echo "issue-rule-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
