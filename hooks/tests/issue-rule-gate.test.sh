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

expect deny "gate denies CreateIssue when rule is unread" "$(new_create_call n1)"
expect deny "gate denies CreateIssue when input has id key" '{"tool_name":"mcp__linear__CreateIssue","session_id":"s1","tool_input":{"id":"SH-1","title":"x"}}'
expect allow "gate allows UpdateIssue when rule is unread" "$(new_update_call)"
expect allow "gate allows UpdateIssue when input has no id" '{"tool_name":"mcp__linear__UpdateIssue","session_id":"s1","tool_input":{"title":"x"}}'
expect allow "gate allows read of rule file by agent n1" "$(read_call "$rule_file" n1)"
expect allow "gate allows CreateIssue when agent has read rule" "$(new_create_call n1)"
expect deny "gate denies CreateIssue when only another agent read rule" "$(new_create_call n2)"
expect allow "gate allows CreateComment call" '{"tool_name":"mcp__linear__CreateComment","session_id":"s1","tool_input":{"body":"x"}}'
expect allow "gate allows call to case variant of CreateIssue" '{"tool_name":"mcp__linear__createissue","session_id":"s1","tool_input":{"title":"x"}}'

expect deny "gate denies save_issue create when rule is unread" "$(create_call a1)"
expect allow "gate allows save_issue update when rule is unread" "$(update_call VOL-1)"
expect deny "gate denies save_issue create when id is null" '{"tool_name":"mcp__linear__save_issue","session_id":"s1","tool_input":{"id":null,"title":"x"}}'
expect deny "gate denies save_issue create when id is empty" '{"tool_name":"mcp__linear__save_issue","session_id":"s1","tool_input":{"id":"","title":"x"}}'
expect allow "gate allows call to another Linear tool" '{"tool_name":"mcp__linear__save_comment","session_id":"s1","tool_input":{"issueId":"VOL-1","body":"x"}}'
expect allow "gate allows hook input when unparsable" 'not json'

expect allow "gate allows read of another file" "$(read_call /home/josh/gamedev/volley-ai/trunk_dev_cycle/feedback_other.md a1)"
expect deny "gate denies save_issue create when only another file is read" "$(create_call a1)"

expect allow "gate allows read of rule file" "$(read_call "$rule_file" a1)"
expect allow "gate allows save_issue create when agent has read rule" "$(create_call a1)"
expect deny "gate denies save_issue create when another agent read rule" "$(create_call a2)"

main_create='{"tool_name":"mcp__linear__save_issue","session_id":"s1","tool_input":{"title":"x"}}'
expect deny "gate denies main agent create when only subagents read rule" "$main_create"

touch -d '90 minutes ago' "$VOLLEY_ISSUE_RULE_STAMP_DIRECTORY/s1.a1.stamp"
expect deny "gate denies save_issue create when read stamp is 90 minutes old" "$(create_call a1)"

expect allow "gate allows read of rule file by agent a4" "$(read_call "$rule_file" a4)"
touch -d '30 minutes ago' "$VOLLEY_ISSUE_RULE_STAMP_DIRECTORY/s1.a4.stamp"
expect allow "gate allows save_issue create when read stamp is 30 minutes old" "$(create_call a4)"

other_session_create='{"tool_name":"mcp__linear__save_issue","session_id":"s2","agent_id":"a4","tool_input":{"title":"x"}}'
expect deny "gate denies save_issue create when only another session read rule" "$other_session_create"

reason="$(printf '%s' "$(create_call a3)" | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"

if [[ "$reason" == *"$rule_file"* ]]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (gate names rule file in deny reason): missing the file to read"
fi

if [[ "$reason" == *"Josh's say-so still files the issue"* ]]; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (gate says in deny reason that yes from Josh files issue): missing that Josh's say-so files the issue"
fi

rm -rf "$VOLLEY_ISSUE_RULE_STAMP_DIRECTORY"
echo "issue-rule-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
