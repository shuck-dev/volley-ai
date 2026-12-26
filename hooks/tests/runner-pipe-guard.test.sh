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
expect deny "guard denies watch-ci when piped through grep and tail" 'scripts/pr/watch-ci.sh 1577 abc123 2>&1 | grep -v noise | tail -4'
expect deny "guard denies watch-ci when called by absolute path and piped" '/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "guard denies watch-merge when piped" 'scripts/pr/watch-merge.sh 1577 | head -5'
expect deny "guard denies run_gut when piped" '.ci/run_gut.sh | tail -20'
expect deny "guard denies gut when piped by dot-slash path" './.ci/gut.sh res://tests | tail'
expect deny "guard denies .ci shell check when piped" '.ci/check_asset_size.sh | head'
expect deny "guard denies .ci python check when piped" 'python3 .ci/check_comments.py a.gd | head'
expect deny "guard denies lefthook run when piped" 'lefthook run pre-commit 2>&1 | tail -3'
expect deny "guard denies runner when piped with |&" 'scripts/pr/watch-ci.sh 1577 abc |& tail'
expect deny "guard denies piped runner when after && chain" 'cd /x && git push && scripts/pr/watch-ci.sh 1577 abc | tail -4'
expect deny "guard denies piped runner when after semicolon" 'git fetch; scripts/pr/watch-ci.sh 1577 abc | tail -4'
expect deny "guard denies piped runner when on later line" $'git fetch\nscripts/pr/watch-ci.sh 1577 abc | tail -4'
expect deny "guard denies piped runner when environment assignment comes first" 'GH_TOKEN=x scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "guard denies piped runner when wrapped in bash" 'bash scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "guard denies piped runner when wrapped in timeout" 'timeout 600 scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "guard denies piped runner when pipe is inside bash -c" "bash -c 'scripts/pr/watch-ci.sh 1577 abc | tail'"
expect deny "guard denies runner when bash -c output is piped" "bash -c 'scripts/pr/watch-ci.sh 1577 abc' | tail"
expect deny "guard denies piped runner when inside command substitution" 'result=$(scripts/pr/watch-ci.sh 1577 abc 2>&1 | tail -4)'
expect deny "guard denies piped runner when inside backticks" 'result=`scripts/pr/watch-ci.sh 1577 abc | tail -4`'
expect deny "guard denies piped runner when inside double quoted substitution" 'echo "$(scripts/pr/watch-ci.sh 1577 abc | tail -4)"'
expect deny "guard denies runner when subshell group around it is piped" '(cd /x && scripts/pr/watch-ci.sh 1577 abc) 2>&1 | tail'
expect deny "guard denies runner when brace group around it is piped" '{ scripts/pr/watch-ci.sh 1577 abc; } 2>&1 | tail'
expect deny "guard denies piped runner when inside if condition" 'if scripts/pr/watch-ci.sh 1577 abc | tail -1; then echo ok; fi'
expect deny "guard denies piped runner when inside loop body" 'for sha in a b; do scripts/pr/watch-ci.sh 1577 $sha | tail -1; done'
expect deny "guard denies runner when in middle of pipeline" 'echo go | scripts/pr/watch-ci.sh 1577 abc | tail'
expect deny "guard denies runner when only stderr is redirected before pipe" 'scripts/pr/watch-ci.sh 1577 abc 2>/dev/null | tail'
expect deny "guard denies runner when piped with stderr merged" 'scripts/pr/watch-ci.sh 1577 abc 2>&1 | tee out.log'

expect deny "guard denies piped runner when after length expansion" 'echo ${#x} && scripts/pr/watch-ci.sh 1 a | tail'
expect deny "guard denies piped runner when after arithmetic expansion" 'echo $((1+2)) && scripts/pr/watch-ci.sh 1 a | tail'
expect deny "guard denies piped runner when after unrelated heredoc" $'cat > f <<EOF\na | b\nEOF\nscripts/pr/watch-ci.sh 1 a | tail'
expect deny "guard denies piped runner when inside extglob substitution" $'shopt -s extglob\necho @($(.ci/run_gut.sh | tail))'
expect deny "guard denies piped runner when timeout takes signal flag" 'timeout -s KILL 60 scripts/pr/watch-ci.sh 1 a | tail'
expect allow "guard allows piped make command" 'make test | tail'

expect allow "guard allows runner when unpiped" 'scripts/pr/watch-ci.sh 1577 abc'
expect allow "guard allows runner when stderr is merged without pipe" 'scripts/pr/watch-ci.sh 1577 abc 2>&1'
expect allow "guard allows runner when redirected to file" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1'
expect allow "guard allows runner when redirected then exit code is echoed" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1; echo exit=$?'
expect allow "guard allows runner when unpiped then exit code is echoed" 'scripts/pr/watch-ci.sh 1577 abc; echo exit=$?'
expect allow "guard allows runner when append redirected" 'scripts/pr/watch-ci.sh 1577 abc >> /tmp/ci.log 2>&1'
expect allow "guard allows runner when redirected with &>" 'scripts/pr/watch-ci.sh 1577 abc &> /tmp/ci.log'
expect allow "guard allows runner when stdout is redirected before pipe" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log | tail'
expect allow "guard allows read of output file after redirected runner" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1; tail -n 50 /tmp/ci.log'
expect allow "guard allows runner when pipe is inside substitution argument" 'scripts/pr/watch-ci.sh 1577 $(git rev-parse HEAD | head -c 40)'
expect allow "guard allows runner when pipe is inside quoted substitution argument" 'scripts/pr/watch-ci.sh 1577 "$(git rev-parse HEAD | cut -c1-40)"'
expect allow "guard allows unrelated pipe when before runner in chain" 'git log --oneline | head -3 && scripts/pr/watch-ci.sh 1577 abc'
expect allow "guard allows unrelated pipe when after runner and semicolon" 'scripts/pr/watch-ci.sh 1577 abc; git log | head -3'
expect allow "guard allows unrelated pipe when in later command" 'scripts/pr/watch-ci.sh 1577 abc && gh pr view 1577 | head'
expect allow "guard allows outer pipe when runner output is captured" 'echo $(scripts/pr/watch-ci.sh 1577 abc) | tail -1'
expect allow "guard allows runner name when it is grep argument" 'grep -rn watch-ci.sh docs | head'
expect allow "guard allows runner path when it is git argument" 'git log --oneline -- .ci/check_comments.py | head'
expect allow "guard allows piped cat of runner" 'cat .ci/gut.sh | head -20'
expect allow "guard allows piped ls of runner directory" 'ls .ci/ | head'
expect allow "guard allows runner name when inside quoted string" 'echo "run watch-ci.sh | tail is wrong" | cat'
expect allow "guard allows runner name when inside single quotes" "echo 'scripts/pr/watch-ci.sh | tail'"
expect allow "guard allows runner name when inside comment" $'git status # never watch-ci.sh | tail\n'
expect allow "guard allows runner name when inside heredoc body" $'git commit -m "$(cat <<\'EOF\'\nfix: x\n\nscripts/pr/watch-ci.sh 1 a | tail\nEOF\n)"'
expect allow "guard allows piped lefthook install" 'lefthook install | tail'
expect allow "guard allows runner when pipe feeds input to it" 'echo hi | scripts/pr/watch-ci.sh 1577 abc'
expect allow "guard allows runner when followed by logical or" 'scripts/pr/watch-ci.sh 1577 abc || echo failed'
expect allow "guard allows runner when redirected and run in background" 'scripts/pr/watch-ci.sh 1577 abc > /tmp/ci.log 2>&1 &'
expect allow "guard allows runner group when redirected to file" '(scripts/pr/watch-ci.sh 1577 abc) > /tmp/ci.log 2>&1 | tail'
expect allow "guard allows pipe when no runner is present" 'git status | head'
expect allow "guard allows empty command" ''
expect allow "guard allows command when quote is unbalanced" "echo 'unterminated | tail"

not_bash="$(jq -n '{tool_name: "Read", tool_input: {command: "scripts/pr/watch-ci.sh 1 a | tail"}}' | "$hook")"
if [ "$not_bash" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (guard returns empty object when tool is not Bash): got $not_bash"; fi

reason="$(jq -n '{tool_name: "Bash", tool_input: {command: "scripts/pr/watch-ci.sh 1 a | tail"}}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
if [[ "$reason" == *"exit code"* && "$reason" == *"unpiped"* && "$reason" == *"whole file"* ]]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (guard says in deny reason to run runner unpiped and read whole file): got $reason"; fi

garbage="$(printf 'not json' | "$hook")"
if [ "$garbage" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (guard returns empty object when stdin is not JSON): got $garbage"; fi

echo "runner-pipe-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
