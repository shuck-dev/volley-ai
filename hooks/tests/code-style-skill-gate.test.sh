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

expect allow "gate allows load of code-style skill" "$(skill_call code-style)"
expect allow "gate allows gd edit when skill is loaded" "$(main_edit scripts/ball.gd)"
expect allow "gate allows gdshader edit when skill is loaded" "$(main_edit shaders/ball.gdshader)"
expect allow "gate allows gdshaderinc write when skill is loaded" "$(write_call shaders/common.gdshaderinc main)"
expect allow "gate allows md edit when skill is loaded" "$(main_edit BEST_PRACTICES.md)"
expect deny "gate denies subagent gd edit when only main agent loaded skill" "$(edit_call scripts/ball.gd a1)"

expect allow "gate allows subagent read of skill file" "$(read_call /home/josh/gamedev/volley/.claude/skills/code-style/SKILL.md a1)"
expect allow "gate allows subagent gd edit when it has read skill file" "$(edit_call scripts/ball.gd a1)"
expect allow "gate allows read of another file" "$(read_call /home/josh/gamedev/volley/CODE_STYLE.md a2)"
expect deny "gate denies gd edit when another subagent read skill file" "$(edit_call scripts/ball.gd a2)"

touch -d '90 minutes ago' "$VOLLEY_CODE_STYLE_STAMP_DIRECTORY/s1.main.stamp"
expect deny "gate denies gd edit when skill stamp is 90 minutes old" "$(main_edit scripts/ball.gd)"

touch -d '30 minutes ago' "$VOLLEY_CODE_STYLE_STAMP_DIRECTORY/s1.main.stamp"
expect allow "gate allows gd edit when skill stamp is 30 minutes old" "$(main_edit scripts/ball.gd)"

other_session_edit='{"tool_name":"Edit","session_id":"s2","tool_input":{"file_path":"scripts/ball.gd"}}'
expect deny "gate denies gd edit when only another session loaded skill" "$other_session_edit"

rm -rf "$VOLLEY_CODE_STYLE_STAMP_DIRECTORY"
echo "code-style-skill-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
