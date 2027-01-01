#!/usr/bin/env bash
# Puts the rule for when work earns an issue in front of a Linear issue create.
# A Read of the rule's node stamps the time, and a create is denied without a fresh stamp.
# A create is a CreateIssue, or a save_issue with no id. An UpdateIssue is never a create.

set -uo pipefail

# shellcheck source=hooks/reminder-window.sh
source "$(dirname "${BASH_SOURCE[0]}")/reminder-window.sh"

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)"
session="$(jq -r '.session_id // "session"' <<<"$input" 2>/dev/null)"
agent="$(jq -r '.agent_id // "main"' <<<"$input" 2>/dev/null)"
stamp_directory="${VOLLEY_ISSUE_RULE_STAMP_DIRECTORY:-${XDG_RUNTIME_DIR:-/tmp}/volley-issue-rule}"
stamp="$stamp_directory/$session.$agent.stamp"
rule_file="/home/josh/gamedev/volley-ai/trunk_dev_cycle/feedback_when_work_earns_an_issue.md"

allow() { echo '{}'; exit 0; }

case "$tool_name" in
  Read)
    path="$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)"

    if [ "$path" = "$rule_file" ]; then
      mkdir -p "$stamp_directory" 2>/dev/null
      touch "$stamp" 2>/dev/null
    fi
    allow
    ;;
  mcp__linear__save_issue | mcp__linear__CreateIssue) ;;
  *) allow ;;
esac

if [ "$tool_name" = "mcp__linear__save_issue" ]; then
  issue_id="$(jq -r '.tool_input.id // empty' <<<"$input" 2>/dev/null)"
  [ -n "$issue_id" ] && allow
fi

if stamp_is_fresh "$stamp"; then
  allow
fi

say_so="The tables there decide whether to propose an issue. Josh's say-so still files the issue. Show him the draft's text in chat first. If he asked for it or said yes to it, save it without asking again."

jq -n --arg rule_file "$rule_file" --arg minutes "$reminder_window_minutes" --arg say_so "$say_so" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: ("Creating a Linear issue: read " + $rule_file + " first, then retry. " + $say_so + " The read must fall within the last " + $minutes + " minutes.")
  }
}'
