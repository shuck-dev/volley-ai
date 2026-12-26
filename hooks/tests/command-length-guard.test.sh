#!/usr/bin/env bash
# shellcheck disable=SC2016
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/command-length-guard.py"
passed=0
failed=0

check() {
  local want="$1" label="$2" payload="$3"
  local got=allow output

  if output="$("$hook" <<<"$payload")" && grep -q '"deny"' <<<"$output"; then
    got=deny
  fi

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

expect() {
  check "$1" "$2" "$(jq -n --arg command "$3" '{tool_name: "Bash", tool_input: {command: $command}}')"
}

at_limit="$(printf 'x%.0s' {1..400})"
prose="$(printf 'the lamp is lit and %.0s' {1..40})"
steps="$(printf 'git -C /barn/loft show HEAD:ladder.md; %.0s' {1..12})"

expect allow "a short command" 'git status -sb'
expect allow "a command at the limit" "$at_limit"
expect deny "a command one character over" "${at_limit}x"
expect deny "a chain of steps" "$steps"
expect deny "a script in a heredoc" "python3 - <<'E'"$'\n'"$prose"$'\nE'

expect allow "a long commit message" "git commit -s -m \"$prose\" -- ladder.md"
expect allow "a long commit message after -C" "git -C /barn commit -s -m '$prose'"
expect allow "a commit message in a heredoc" "git commit -s -m \"\$(cat <<'EOF'"$'\n'"docs: \"light\" the lamp"$'\n\n'"$prose"$'\nEOF\n)"'
expect allow "a long pull request body" "gh pr create --draft --title \"docs: lamp\" --body \"$prose\""
expect allow "a long workflow body" "gh workflow run bot-review.yml -f pr=1 -f body=\"$prose\""
expect deny "a chain after a commit message" "git commit -s -m \"docs: lamp\"; $steps"
expect deny "a chain inside bash -c" "bash -c \"$steps\""
expect deny "long -m text to another program" "python3 -m \"$prose\""
expect deny "long -m text to another program beside gh" "gh pr view 1; python3 -m \"$prose\""
expect deny "steps run inside a commit message" "git commit -s -m \"\$($steps)\""
expect deny "steps run inside an unquoted heredoc" $'git commit -F - <<EOF\n$('"$steps"$')\nEOF'
expect deny "a script heredoc beside a commit" "git commit -m \"docs: lamp\"; python3 - <<'E'"$'\n'"$prose"$'\nE'

expect allow "a message after joined flags" "git commit -am \"$prose\""
expect allow "a message joined by an equals sign" "git commit --message=\"$prose\""
expect allow "a message read from a heredoc" "git commit -s -F - <<'EOF'"$'\n'"\`light\` $prose"$'\nEOF'
expect allow "a body in a raw field" "gh api repos/a/b/pulls/1/comments --raw-field body=\"$prose\""
expect allow "a field quoted whole" "gh api repos/a/b/pulls/1/comments -f \"body=$prose\""
expect allow "release notes" "gh release create v1 --notes \"$prose\""

check allow "another tool" "$(jq -n --arg text "$steps" '{tool_name: "Write", tool_input: {command: $text}}')"
check allow "unreadable input" 'not json'

reason="$(jq -n --arg command "$steps" '{tool_name: "Bash", tool_input: {command: $command}}' | "$hook")"

if grep -q 'one step per Bash call' <<<"$reason"; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL: the deny says how to split the command, got $reason"
fi

echo "command-length-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
