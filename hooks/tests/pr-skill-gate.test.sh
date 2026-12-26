#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/pr-skill-gate.sh"
export VOLLEY_PR_SKILL_STAMP
VOLLEY_PR_SKILL_STAMP="$(mktemp -u)"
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

bash_call() {
  jq -n --arg command "$1" '{tool_name: "Bash", tool_input: {command: $command}}'
}

skill_call() {
  jq -n --arg skill "$1" '{tool_name: "Skill", tool_input: {skill: $skill}}'
}

rm -f "$VOLLEY_PR_SKILL_STAMP"
expect deny "gate denies pr create when no skill is loaded" "$(bash_call "gh pr create --draft --title 'fix: x' --body-file body.md")"
expect deny "gate denies pr body edit when no skill is loaded" "$(bash_call "gh pr edit 12 --body-file body.md")"
expect deny "gate denies pr title edit when no skill is loaded" "$(bash_call "gh pr edit 12 --title 'fix: y'")"
expect allow "gate allows pr label edit" "$(bash_call "gh pr edit 12 --add-label asset")"
expect allow "gate allows pr ready" "$(bash_call "gh pr ready 12")"
expect allow "gate allows pr view when later command mentions --title" "$(bash_call "gh pr view 12 --json title; echo --title")"
expect allow "gate allows load of another skill" "$(skill_call commits)"
expect deny "gate denies pr create when only another skill is loaded" "$(bash_call "gh pr create --title t --body b")"

expect allow "gate allows load of pr skill" "$(skill_call pr)"
expect allow "gate allows pr create when pr skill is loaded" "$(bash_call "gh pr create --draft --title 'fix: x' --body-file body.md")"
expect allow "gate allows pr body edit when pr skill is loaded" "$(bash_call "gh pr edit 12 --body-file body.md")"

touch -d '20 minutes ago' "$VOLLEY_PR_SKILL_STAMP"
expect deny "gate denies pr create when skill stamp is stale" "$(bash_call "gh pr create --title t --body b")"

rm -f "$VOLLEY_PR_SKILL_STAMP"
echo "pr-skill-gate hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
