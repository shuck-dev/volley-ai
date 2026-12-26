#!/usr/bin/env bash
# Covers review-verdict-guard.sh.
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/review-verdict-guard.sh"
passed=0
failed=0

expect() {
  local want="$1" label="$2" command="$3" tool="${4:-Bash}" output got
  output="$(jq -nc --arg tool "$tool" --arg command "$command" '{tool_name: $tool, tool_input: {command: $command}}' | "$hook")"

  if grep -q '"deny"' <<<"$output"; then got=deny; else got=allow; fi

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL: $label (want $want, got $output)"
  fi
}

expect deny "guard denies review comment when it carries verdict body" "gh pr review 1 --comment --body x"
expect allow "guard allows review comment when body is empty" 'gh pr review 1 --comment --body ""'
expect allow "guard allows approval when it carries body" "gh pr review 1 --approve --body x"
expect deny "guard denies reviews call when it has body only" "gh api repos/o/r/pulls/1/reviews -f body=x"
expect allow "guard allows reviews call when it has comments too" "gh api repos/o/r/pulls/1/reviews -f body=x -f comments=y"
expect allow "guard allows review command when tool is not Bash" "gh pr review 1 --comment --body x" Read

echo "review-verdict-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
