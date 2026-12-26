#!/usr/bin/env bash
# A project runner whose output is piped is denied. Unpiped, redirected and unrelated pipes pass.
# shellcheck disable=SC2016
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/runner-pipe-guard.py"
passed=0
failed=0

expect() {
  local want="$1" label="$2" command="$3"
  local got=allow output

  if output="$(jq -n --arg command "$command" '{tool_name: "Bash", tool_input: {command: $command}}' | "$hook")" && grep -q '"deny"' <<<"$output"; then
    got=deny
  fi

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

# The case that started this: the pipe cut the check list and swapped the exit code.
expect deny "watch-ci piped through grep and tail" 'scripts/pr/watch-ci.sh 1577 abc123 2>&1 | grep -v noise | tail -4'
expect deny "watch-ci by absolute path" '/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "watch-merge piped" 'scripts/pr/watch-merge.sh 1577 | head -5'
expect deny "run_gut piped" '.ci/run_gut.sh | tail -20'
expect deny "gut piped, dot-slash path" './.ci/gut.sh res://tests | tail'
expect deny "any .ci shell check" '.ci/check_asset_size.sh | head'
expect deny "any .ci python check" 'python3 .ci/check_comments.py a.gd | head'
expect deny "lefthook run piped" 'lefthook run pre-commit 2>&1 | tail -3'
expect deny "pipe-stderr operator" 'scripts/pr/watch-ci.sh 1577 abc |& tail'
expect deny "after && chain" 'cd /x && git push && scripts/pr/watch-ci.sh 1577 abc | tail -4'
expect deny "after a semicolon" 'git fetch; scripts/pr/watch-ci.sh 1577 abc | tail -4'
expect deny "after a newline" $'git fetch\nscripts/pr/watch-ci.sh 1577 abc | tail -4'
expect deny "env assignment prefix" 'GH_TOKEN=x scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "bash wrapper" 'bash scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "timeout wrapper" 'timeout 600 scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "bash -c inner pipe" "bash -c 'scripts/pr/watch-ci.sh 1577 abc | tail'"
expect deny "bash -c piped outside" "bash -c 'scripts/pr/watch-ci.sh 1577 abc' | tail"
expect deny "inside a command substitution" 'result=$(scripts/pr/watch-ci.sh 1577 abc 2>&1 | tail -4)'
expect deny "inside backticks" 'result=`scripts/pr/watch-ci.sh 1577 abc | tail -4`'
expect deny "inside double quotes substitution" 'echo "$(scripts/pr/watch-ci.sh 1577 abc | tail -4)"'
expect deny "subshell group piped" '(cd /x && scripts/pr/watch-ci.sh 1577 abc) 2>&1 | tail'
expect deny "brace group piped" '{ scripts/pr/watch-ci.sh 1577 abc; } 2>&1 | tail'
expect deny "in an if condition" 'if scripts/pr/watch-ci.sh 1577 abc | tail -1; then echo ok; fi'
expect deny "in a loop body" 'for sha in a b; do scripts/pr/watch-ci.sh 1577 $sha | tail -1; done'
expect deny "runner mid-pipeline" 'echo go | scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "stderr-only redirect still pipes stdout" 'scripts/pr/watch-ci.sh 1577 abc 2>/dev/null | tail'
expect deny "stdout dup of stderr pipe" 'scripts/pr/watch-ci.sh 1577 abc 2>&1 | tee out.log'

expect deny "after a length expansion" 'echo ${#x} && scripts/pr/watch-ci.sh 1 a | tail'
expect deny "after arithmetic expansion" 'echo $((1+2)) && scripts/pr/watch-ci.sh 1 a | tail'
expect deny "after an unrelated heredoc" $'cat > f <<EOF\na | b\nEOF\nscripts/pr/watch-ci.sh 1 a | tail'
expect deny "runner piped inside an extglob substitution" $'shopt -s extglob\necho @($(.ci/run_gut.sh | tail))'
expect deny "timeout with a signal flag" 'timeout -s KILL 60 scripts/pr/watch-ci.sh 1 a | tail'
expect allow "make is not a runner" 'make test | tail'

expect allow "unpiped" 'scripts/pr/watch-ci.sh 1577 abc'
expect allow "unpiped with stderr merged" 'scripts/pr/watch-ci.sh 1577 abc 2>&1'
expect allow "redirect to file" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1'
expect allow "redirect then echo exit" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1; echo exit=$?'
expect allow "echo exit after unpiped" 'scripts/pr/watch-ci.sh 1577 abc; echo exit=$?'
expect allow "append redirect" 'scripts/pr/watch-ci.sh 1577 abc >> /tmp/ci.log 2>&1'
expect allow "&> redirect" 'scripts/pr/watch-ci.sh 1577 abc &> /tmp/ci.log'
expect allow "stdout redirected, later pipe takes nothing" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log | tail'
expect allow "read the file afterwards" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1; tail -n 50 /tmp/ci.log'
expect allow "pipe inside a substitution argument" 'scripts/pr/watch-ci.sh 1577 $(git rev-parse HEAD | head -c 40)'
expect allow "substitution argument with a pipe, quoted" 'scripts/pr/watch-ci.sh 1577 "$(git rev-parse HEAD | cut -c1-40)"'
expect allow "unrelated pipe earlier in a chain" 'git log --oneline | head -3 && scripts/pr/watch-ci.sh 1577 abc'
expect allow "unrelated pipe after a semicolon" 'scripts/pr/watch-ci.sh 1577 abc; git log | head -3'
expect allow "unrelated pipe in a later command" 'scripts/pr/watch-ci.sh 1577 abc && gh pr view 1577 | head'
expect allow "runner output captured, then outer pipe" 'echo $(scripts/pr/watch-ci.sh 1577 abc) | tail -1'
expect allow "runner named in a grep argument" 'grep -rn watch-ci.sh docs | head'
expect allow "runner path as an argument to git" 'git log --oneline -- .ci/check_comments.py | head'
expect allow "cat of a runner" 'cat .ci/gut.sh | head -20'
expect allow "ls of the runner directory" 'ls .ci/ | head'
expect allow "runner named in a quoted string" 'echo "run watch-ci.sh | tail is wrong" | cat'
expect allow "runner named in single quotes" "echo 'scripts/pr/watch-ci.sh | tail'"
expect allow "runner named in a comment" $'git status # never watch-ci.sh | tail\n'
expect allow "runner named in a heredoc body" $'git commit -m "$(cat <<\'EOF\'\nfix: x\n\nscripts/pr/watch-ci.sh 1 a | tail\nEOF\n)"'
expect allow "lefthook install is not a run" 'lefthook install | tail'
expect allow "pipe into a runner is not its output" 'echo hi | scripts/pr/watch-ci.sh 1577 abc'
expect allow "logical or is not a pipe" 'scripts/pr/watch-ci.sh 1577 abc || echo failed'
expect allow "background" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1 &'
expect allow "group redirected to a file" '(scripts/pr/watch-ci.sh 1577 abc) > /tmp/ci.log 2>&1 | tail'
expect allow "no runner at all" 'git status | head'
expect allow "empty command" ''
expect allow "unbalanced quote fails open" "echo 'unterminated | tail"

not_bash="$(jq -n '{tool_name: "Read", tool_input: {command: "scripts/pr/watch-ci.sh 1 a | tail"}}' | "$hook")"
if [ "$not_bash" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (non-Bash tool): got $not_bash"; fi

reason="$(jq -n '{tool_name: "Bash", tool_input: {command: "scripts/pr/watch-ci.sh 1 a | tail"}}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
if [[ "$reason" == *"exit code"* && "$reason" == *"unpiped"* && "$reason" == *"whole file"* ]]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (message): got $reason"; fi

garbage="$(printf 'not json' | "$hook")"
if [ "$garbage" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (garbage stdin): got $garbage"; fi

echo "runner-pipe-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
