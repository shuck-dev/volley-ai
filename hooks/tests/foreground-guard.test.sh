#!/usr/bin/env bash
# A capture, Godot import, headless run or suite run is denied in the foreground. Naming one passes.
# shellcheck disable=SC2016
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/foreground-guard.py"
passed=0
failed=0

check() {
  local label="$1" want="$2" got="$3"

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

# The third argument is the call's run_in_background value, left out of the input when empty.
expect() {
  local want="$1" label="$2" command="$3" background="${4:-}"
  local got=allow output

  output="$(jq -n --arg command "$command" --argjson background "${background:-null}" \
    '{tool_name: "Bash", tool_input: ({command: $command, run_in_background: $background} | del(..|nulls))}' | "$hook")"

  if grep -q '"deny"' <<<"$output"; then
    got=deny
  fi

  check "$label" "$want" "$got"
}

expect deny "guard denies layout capture called by path" 'scripts/dev/capture/capture.sh --out build/layout-capture/x'
expect deny "guard denies headless godot called by absolute path" '/usr/bin/godot --headless --path . -s tool.gd'
expect deny "guard denies suite when wrapped in timeout" 'timeout 15 ./.ci/run_gut.sh'
expect deny "guard denies import when timeout long flags take values" 'timeout --kill-after 5 --signal KILL 15 godot --import'
expect deny "guard denies godot when environment assignment comes first" 'HOME=/tmp/zz godot --headless --path .'
expect deny "guard denies suite when chained after cd" 'cd /tmp/tree && ./.ci/run_gut.sh'
expect deny "guard denies capture when bash runs script" 'bash scripts/dev/capture/capture.sh'
expect deny "guard denies import when inside bash -c" "bash -c 'godot --import'"
expect deny "guard denies suite when run_in_background is false" './.ci/run_gut.sh' false

expect allow "guard allows suite when run in background" 'timeout 15 ./.ci/run_gut.sh' true
expect allow "guard allows godot without import or headless flag" 'godot --path . --editor'
expect allow "guard allows flag when it belongs to another command in chain" 'godot --version && echo --headless'
expect allow "guard allows grep pattern naming godot import" 'grep -rn "godot --headless --import" skills/'
expect allow "guard allows script when it is file path argument" 'shellcheck .ci/run_gut.sh scripts/dev/capture/capture.sh'
expect allow "guard allows git commit message naming slow commands" $'git commit -m "$(cat <<\'EOF\'\nfix: x\n\ngodot --import; ./.ci/run_gut.sh\nEOF\n)"'
expect allow "guard allows command -v lookup" 'command -v capture.sh'

not_bash="$(jq -n '{tool_name: "Read", tool_input: {command: "godot --import"}}' | "$hook")"
check "guard returns empty object when tool is not Bash" '{}' "$not_bash"

garbage="$(printf 'not json' | "$hook")"
check "guard returns empty object when stdin is not JSON" '{}' "$garbage"

wrong_shape="$(printf '{"tool_name": "Bash", "tool_input": "godot --import"}' | "$hook")"
check "guard returns empty object when tool_input is not an object" '{}' "$wrong_shape"

reason="$(jq -n '{tool_name: "Bash", tool_input: {command: "godot --import"}}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
[[ "$reason" == *"same command"*"run_in_background: true"* ]] && named=yes || named=no
check "guard asks for same command in background in deny reason" yes "$named"

echo "foreground-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
