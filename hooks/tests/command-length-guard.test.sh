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

expect allow "guard allows short command" 'git status -sb'
expect allow "guard allows command when it is 400 characters long" "$at_limit"
expect deny "guard denies command when it is 401 characters long" "${at_limit}x"
expect deny "guard denies chain of steps" "$steps"
expect deny "guard denies script in heredoc" "python3 - <<'E'"$'\n'"$prose"$'\nE'

expect allow "guard allows long commit message" "git commit -s -m \"$prose\" -- ladder.md"
expect allow "guard allows long commit message when git takes -C" "git -C /barn commit -s -m '$prose'"
expect allow "guard allows commit message when it is in heredoc" "git commit -s -m \"\$(cat <<'EOF'"$'\n'"docs: \"light\" the lamp"$'\n\n'"$prose"$'\nEOF\n)"'
expect allow "guard allows long pull request body" "gh pr create --draft --title \"docs: lamp\" --body \"$prose\""
expect allow "guard allows long workflow body" "gh workflow run bot-review.yml -f pr=1 -f body=\"$prose\""
expect deny "guard denies chain that follows commit message" "git commit -s -m \"docs: lamp\"; $steps"
expect deny "guard denies chain when inside bash -c" "bash -c \"$steps\""
expect deny "guard denies long -m text when program is not git" "python3 -m \"$prose\""
expect deny "guard denies long -m text to another program when gh command comes first" "gh pr view 1; python3 -m \"$prose\""
expect deny "guard denies steps that run inside commit message" "git commit -s -m \"\$($steps)\""
expect deny "guard denies steps that run inside unquoted heredoc" $'git commit -F - <<EOF\n$('"$steps"$')\nEOF'
expect deny "guard denies script heredoc that follows commit" "git commit -m \"docs: lamp\"; python3 - <<'E'"$'\n'"$prose"$'\nE'

expect allow "guard allows long message when -m is joined to other flags" "git commit -am \"$prose\""
expect allow "guard allows long message when joined by equals sign" "git commit --message=\"$prose\""
expect allow "guard allows long message when read from heredoc" "git commit -s -F - <<'EOF'"$'\n'"\`light\` $prose"$'\nEOF'
expect allow "guard allows long body when in raw field" "gh api repos/a/b/pulls/1/comments --raw-field body=\"$prose\""
expect allow "guard allows long field when quoted whole" "gh api repos/a/b/pulls/1/comments -f \"body=$prose\""
expect allow "guard allows long release notes" "gh release create v1 --notes \"$prose\""

check allow "guard allows long command when tool is not Bash" "$(jq -n --arg text "$steps" '{tool_name: "Write", tool_input: {command: $text}}')"
check allow "guard allows hook input when unreadable" 'not json'

reason="$(jq -n --arg command "$steps" '{tool_name: "Bash", tool_input: {command: $command}}' | "$hook")"

if grep -q 'one step per Bash call' <<<"$reason"; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL: guard says in deny reason how to split command, got $reason"
fi

echo "command-length-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
