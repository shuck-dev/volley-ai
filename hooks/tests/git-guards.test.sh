#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/git-guards.sh"
passed=0
failed=0

expect() {
  local want="$1" label="$2" command="$3"
  local got=allow
  if jq -n --arg command "$command" '{tool_name: "Bash", tool_input: {command: $command}}' | "$hook" | grep -q '"deny"'; then
    got=deny
  fi
  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

expect allow "commit then grep -n in a later command" "git commit -q -s -m 'art: nudge the sky'; grep -n DevMenu scene.tscn"
expect allow "commit piped into grep -n" "git commit -s -m 'tidy' 2>&1 | grep -n error"
expect allow "commit then && grep -n" "git commit -s -m 'tidy' && grep -n x file"
expect allow "plain signed commit" "git commit -s -m 'feat: add the guide'"

expect deny "commit -n" "git commit -n -m 'skip hooks'"
expect deny "commit -s -n" "git commit -s -n -m 'skip hooks'"
expect deny "commit --no-verify" "git commit --no-verify -m 'skip hooks'"
expect deny "commit --no-verify after another command" "git add . && git commit -s --no-verify -m x"

expect allow "rm -f of files whose names contain -r" "rm -f /run/user/1000/volley-pr-skill.stamp /tmp/volley-pr-skill.stamp"
expect allow "plain rm of one file" "rm notes.txt"
expect deny "rm -rf" "rm -rf build"
expect deny "rm -fr" "rm -fr build"
expect deny "rm -r -f" "rm -r -f build"
expect deny "rm --recursive --force" "rm --recursive --force build"
expect deny "rm -Rf" "rm -Rf build"
expect allow "rm as a word inside a quoted commit message" "git add a b && git commit -m 'hooks: rm guard reads flags as whole words' && git push"
expect deny "rm chained after another command" "ls && rm notes.txt"
expect deny "rm chained before another command" "rm notes.txt; ls"

echo "git-guards hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
