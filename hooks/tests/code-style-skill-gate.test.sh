#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/code-style-skill-gate.sh"
export VOLLEY_CODE_STYLE_STAMP_DIRECTORY
VOLLEY_CODE_STYLE_STAMP_DIRECTORY="$(mktemp -d)"
passed=0
failed=0

decide() {
  local output

  if output="$(printf '%s' "$1" | "$hook")" && grep -q '"deny"' <<<"$output"; then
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

# Checks which skills the refusal tells the agent to load.
expect_refusal_names() {
  local want="$1" label="$2" input="$3"
  local reason got=""
  reason="$(printf '%s' "$input" | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty')"

  for skill in code-style code-comments; do
    if [[ "$reason" == *"\"$skill\""* && "$reason" == *"/skills/$skill/SKILL.md"* ]]; then
      got="$got${got:+ }$skill"
    fi
  done

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted [$want], got [$got]"
  fi
}

edit_call() {
  jq -n --arg path "$1" --arg agent "$2" \
    '{tool_name: "Edit", session_id: "s1", agent_id: $agent, tool_input: {file_path: $path}}'
}

write_call() {
  jq -n --arg path "$1" --arg agent "$2" \
    '{tool_name: "Write", session_id: "s1", agent_id: $agent, tool_input: {file_path: $path}}'
}

skill_call() {
  jq -n --arg skill "$1" '{tool_name: "Skill", session_id: "s1", tool_input: {skill: $skill}}'
}

read_call() {
  jq -n --arg path "$1" --arg agent "$2" \
    '{tool_name: "Read", session_id: "s1", agent_id: $agent, tool_input: {file_path: $path}}'
}

main_edit() {
  jq -n --arg path "$1" '{tool_name: "Edit", session_id: "s1", tool_input: {file_path: $path}}'
}

echo "--- nothing loaded"
expect deny "gate denies gd edit when no skill is loaded" "$(main_edit scripts/ball.gd)"
expect deny "gate denies tscn write when no skill is loaded" "$(write_call scenes/court.tscn a1)"
expect deny "gate denies gdshader edit when no skill is loaded" "$(main_edit shaders/ball.gdshader)"
expect deny "gate denies gdshaderinc write when no skill is loaded" "$(write_call shaders/common.gdshaderinc a1)"
expect allow "gate allows tres edit" "$(main_edit resources/ball.tres)"
expect allow "gate allows gdshaderx edit" "$(main_edit shaders/ball.gdshaderx)"
expect allow "gate allows gdshader uid sidecar edit" "$(main_edit shaders/ball.gdshader.uid)"
expect allow "gate allows md edit" "$(main_edit BEST_PRACTICES.md)"
expect allow "gate allows md write" "$(write_call docs/shaders.md a1)"
expect allow "gate allows load of another skill" "$(skill_call commits)"
expect deny "gate denies gd edit when only another skill is loaded" "$(main_edit scripts/ball.gd)"
expect_refusal_names "code-style code-comments" "refusal names both skills when neither is loaded" "$(main_edit scripts/ball.gd)"
expect_refusal_names "code-style" "refusal names only code-style for tscn" "$(main_edit scenes/court.tscn)"

echo "--- one skill loaded"
expect allow "gate allows load of code-style skill" "$(skill_call code-style)"
expect allow "gate allows tscn edit when only code-style is loaded" "$(main_edit scenes/court.tscn)"
expect deny "gate denies gd edit when only code-style is loaded" "$(main_edit scripts/ball.gd)"
expect deny "gate denies gdshader edit when only code-style is loaded" "$(main_edit shaders/ball.gdshader)"
expect deny "gate denies gdshaderinc write when only code-style is loaded" "$(write_call shaders/common.gdshaderinc main)"
expect_refusal_names "code-comments" "refusal names only code-comments when code-style is loaded" "$(main_edit scripts/ball.gd)"

expect allow "gate allows subagent read of code-comments file" "$(read_call /x/skills/code-comments/SKILL.md a3)"
expect deny "gate denies subagent gd edit when only code-comments is read" "$(edit_call scripts/ball.gd a3)"
expect deny "gate denies subagent tscn edit when only code-comments is read" "$(edit_call scenes/court.tscn a3)"
expect_refusal_names "code-style" "refusal names only code-style when code-comments is read" "$(edit_call scripts/ball.gd a3)"

echo "--- both skills loaded"
expect allow "gate allows load of code-comments skill" "$(skill_call code-comments)"
expect allow "gate allows gd edit when both skills are loaded" "$(main_edit scripts/ball.gd)"
expect allow "gate allows gdshader edit when both skills are loaded" "$(main_edit shaders/ball.gdshader)"
expect allow "gate allows gdshaderinc write when both skills are loaded" "$(write_call shaders/common.gdshaderinc main)"
expect allow "gate allows md edit when both skills are loaded" "$(main_edit BEST_PRACTICES.md)"
expect deny "gate denies subagent gd edit when only main agent loaded skills" "$(edit_call scripts/ball.gd a1)"

expect allow "gate allows subagent read of code-style file" "$(read_call /home/josh/gamedev/volley/.claude/skills/code-style/SKILL.md a1)"
expect allow "gate allows second subagent read of code-comments file" "$(read_call /home/josh/gamedev/volley/.claude/skills/code-comments/SKILL.md a1)"
expect allow "gate allows subagent gd edit when it has read both skill files" "$(edit_call scripts/ball.gd a1)"
expect allow "gate allows read of another file" "$(read_call /home/josh/gamedev/volley/CODE_STYLE.md a2)"
expect deny "gate denies gd edit when another subagent read skill files" "$(edit_call scripts/ball.gd a2)"

echo "--- stale stamps"
style_stamp="$VOLLEY_CODE_STYLE_STAMP_DIRECTORY/s1.main.code-style.stamp"
comments_stamp="$VOLLEY_CODE_STYLE_STAMP_DIRECTORY/s1.main.code-comments.stamp"

touch -d '90 minutes ago' "$style_stamp"
expect deny "gate denies gd edit when code-style stamp is 90 minutes old" "$(main_edit scripts/ball.gd)"
expect_refusal_names "code-style" "refusal names only stale code-style" "$(main_edit scripts/ball.gd)"

touch -d '30 minutes ago' "$style_stamp"
expect allow "gate allows gd edit when code-style stamp is 30 minutes old" "$(main_edit scripts/ball.gd)"

touch -d '90 minutes ago' "$comments_stamp"
expect deny "gate denies gd edit when code-comments stamp is 90 minutes old" "$(main_edit scripts/ball.gd)"
expect_refusal_names "code-comments" "refusal names only stale code-comments" "$(main_edit scripts/ball.gd)"
expect allow "gate allows tscn edit when code-comments stamp is 90 minutes old" "$(main_edit scenes/court.tscn)"

other_session_edit='{"tool_name":"Edit","session_id":"s2","tool_input":{"file_path":"scripts/ball.gd"}}'
expect deny "gate denies gd edit when only another session loaded skills" "$other_session_edit"

rm -rf "$VOLLEY_CODE_STYLE_STAMP_DIRECTORY"
echo "code-style-skill-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
