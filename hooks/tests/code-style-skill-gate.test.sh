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

expect deny "gd edit with no skill loaded" "$(main_edit scripts/ball.gd)"
expect deny "tscn write with no skill loaded" "$(write_call scenes/court.tscn a1)"
expect deny "gdshader edit with no skill loaded" "$(main_edit shaders/ball.gdshader)"
expect deny "gdshaderinc write with no skill loaded" "$(write_call shaders/common.gdshaderinc a1)"
expect allow "tres edit passes" "$(main_edit resources/ball.tres)"
expect allow "gdshaderx near-miss edit passes" "$(main_edit shaders/ball.gdshaderx)"
expect allow "gdshader uid sidecar edit passes" "$(main_edit shaders/ball.gdshader.uid)"
expect allow "md edit passes" "$(main_edit BEST_PRACTICES.md)"
expect allow "md write passes" "$(write_call docs/shaders.md a1)"
expect allow "another skill does not stamp" "$(skill_call commits)"
expect deny "still denied after another skill" "$(main_edit scripts/ball.gd)"

expect allow "loading the code-style skill" "$(skill_call code-style)"
expect allow "gd edit after loading the skill" "$(main_edit scripts/ball.gd)"
expect allow "gdshader edit after loading the skill" "$(main_edit shaders/ball.gdshader)"
expect allow "gdshaderinc write after loading the skill" "$(write_call shaders/common.gdshaderinc main)"
expect allow "md edit after loading the skill" "$(main_edit BEST_PRACTICES.md)"
expect deny "a subagent needs its own load" "$(edit_call scripts/ball.gd a1)"

expect allow "subagent reads the skill file" "$(read_call /home/josh/gamedev/volley/.claude/skills/code-style/SKILL.md a1)"
expect allow "subagent gd edit after the read" "$(edit_call scripts/ball.gd a1)"
expect allow "another file read does not stamp" "$(read_call /home/josh/gamedev/volley/CODE_STYLE.md a2)"
expect deny "other subagent still denied" "$(edit_call scripts/ball.gd a2)"

touch -d '90 minutes ago' "$VOLLEY_CODE_STYLE_STAMP_DIRECTORY/s1.main.stamp"
expect deny "gd edit with a stale stamp" "$(main_edit scripts/ball.gd)"

touch -d '30 minutes ago' "$VOLLEY_CODE_STYLE_STAMP_DIRECTORY/s1.main.stamp"
expect allow "gd edit with a 30 minute old stamp" "$(main_edit scripts/ball.gd)"

other_session_edit='{"tool_name":"Edit","session_id":"s2","tool_input":{"file_path":"scripts/ball.gd"}}'
expect deny "another session needs its own load" "$other_session_edit"

rm -rf "$VOLLEY_CODE_STYLE_STAMP_DIRECTORY"
echo "code-style-skill-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
