#!/usr/bin/env bash
# A command that runs sleep is denied. The word in a path, an argument or a quoted string passes.
# shellcheck disable=SC2016
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/sleep-guard.sh"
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

expect deny "bare sleep" 'sleep 5'
expect deny "fractional sleep" 'sleep 0.5'
expect deny "sleep then gh" 'sleep 15; gh pr view 1654 --json mergeable'
expect deny "after &&" 'git push && sleep 20 && gh pr checks 1654'
expect deny "after ||" 'gh pr view 1 || sleep 3'
expect deny "after a pipe" 'echo x | sleep 2'
expect deny "after a newline" $'git fetch\nsleep 5\ngh pr view 1'
expect deny "inside a command substitution" 'echo $(sleep 1; date)'
expect deny "inside backticks" 'echo `sleep 1`'
expect deny "inside double quoted substitution" 'echo "$(sleep 1)"'
expect deny "inside an extglob substitution" $'shopt -s extglob\necho @($(sleep 1))'
expect deny "while loop body" 'while ! gh pr checks 1; do sleep 10; done'
expect deny "until loop body" 'until gh pr view 1; do sleep 2; done'
expect deny "for loop body" 'for i in 1 2 3; do sleep 1; done'
expect deny "multiline loop body" $'while true; do\n  gh pr view 1\n  sleep 5\ndone'
expect deny "if branch" 'if true; then sleep 1; fi'
expect deny "subshell" '(sleep 3; echo done)'
expect deny "brace group" '{ sleep 3; echo done; }'
expect deny "background sleep" 'sleep 30 &'
expect deny "absolute path" '/usr/bin/sleep 5'
expect deny "env assignment prefix" 'TZ=UTC sleep 5'
expect deny "timeout wrapper" 'timeout 60 sleep 30'
expect deny "nohup wrapper" 'nohup sleep 30'
expect deny "bash -c" "bash -c 'sleep 5'"
expect deny "bash -c loop" "bash -c 'while true; do sleep 1; done'"
expect deny "time prefix" 'time sleep 1'
expect deny "command wrapper runs sleep" 'command sleep 5'
expect deny "duration suffix" 'sleep 1m'
expect deny "sleep infinity" 'sleep infinity'
expect deny "sudo wrapper" 'sudo sleep 5'
expect deny "sudo with a flag value" 'sudo -u root sleep 5'
expect deny "command -p still runs sleep" 'command -p sleep 5'
expect deny "command -- still runs sleep" 'command -- sleep 5'
expect deny "sleep after a command -v lookup, chained with ;" 'command -v sleep; sleep 5'
expect deny "sleep after a command -v lookup, chained with &&" 'command -v sleep && sleep 5'
expect deny "sleep after a command -v lookup, piped" 'command -v sleep | sleep 5'
expect deny "sleep substituted into a lookup" 'command -v sleep $(sleep 5)'
expect deny "bash -c lookup then sleep" "bash -c 'command -v sleep; sleep 1'"
expect deny "a -v after the command name is not a lookup" 'command sleep 5 -v'
expect deny "a --verbose after the command name is not a lookup" 'command sleep 5 --verbose'
expect deny "command -p with a later -v" 'command -p sleep 5 -v'
expect deny "command --version is not a lookup" 'command --version sleep 5'

expect allow "command -v lookup" 'command -v sleep'
expect allow "command -V lookup" 'command -V sleep'
expect allow "command -v lookup in a chain" 'command -v sleep >/dev/null && echo yes'
expect allow "command -v with a double dash" 'command -v -- sleep'
expect allow "command -pv lookup" 'command -pv sleep'
expect allow "command -v with an assignment prefix" 'x=1 command -v sleep'
expect allow "command -v inside bash -c" "bash -c 'command -v sleep'"
expect allow "which lookup" 'which sleep'
expect allow "type lookup" 'type sleep'
expect allow "path ending in /sleep" 'ls /home/x/sleep'
expect allow "directory named sleep" 'ls scratchpads/sleep/'
expect allow "path argument" 'cat scratchpads/sleep/notes.md'
expect allow "word sleeper" 'echo sleeper'
expect allow "command sleeper" 'sleeper --now'
expect allow "prefix word sleepy" 'sleepy 5'
expect allow "grep for sleep" 'grep sleep file'
expect allow "grep -rn for sleep" 'grep -rn sleep scripts/ | head'
expect allow "sleep as a flag value" 'foo --mode sleep'
expect allow "sleep as a flag" 'foo --sleep 5'
expect allow "git commit message" 'git commit -m "fix: drop the sleep from the poll"'
expect allow "single quoted sleep" "echo 'sleep 5; sleep 6'"
expect allow "double quoted chain" 'echo "a; sleep 5"'
expect allow "sleep in a comment" $'git status # no sleep here\n'
expect allow "sleep in a heredoc body" $'git commit -m "$(cat <<\'EOF\'\nfix: x\n\nsleep 5\nEOF\n)"'
expect allow "variable named sleep" 'sleep=5; echo $sleep'
expect allow "sleep as a grep pattern after a pipe" 'cat f | grep sleep'
expect allow "watch-ci" 'scripts/pr/watch-ci.sh 1654 abc123'
expect allow "gh event listen" 'gh event listen --repo a/b'
expect allow "empty command" ''
expect allow "unbalanced quote fails open" "echo 'unterminated sleep 5"

# Known gaps, listed in hooks/README.md. Flip a row to deny when the guard learns the form.
expect allow "gap: setsid wrapper" 'setsid sleep 5'
expect allow "gap: xargs" 'echo 5 | xargs sleep'
expect allow "gap: eval" 'eval "sleep 5"'
expect allow "gap: piped into bash" 'echo sleep 5 | bash'
expect allow "gap: here-string into bash" 'bash <<< "sleep 5"'
expect allow "gap: python time.sleep" 'python3 -c "import time; time.sleep(5)"'

not_bash="$(jq -n '{tool_name: "Read", tool_input: {command: "sleep 5"}}' | "$hook")"
if [ "$not_bash" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (non-Bash tool): got $not_bash"; fi

reason="$(jq -n '{tool_name: "Bash", tool_input: {command: "sleep 5"}}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
if [[ "$reason" == *"watch-ci.sh <pr> <sha>"* && "$reason" == *"watch-merge.sh"* && "$reason" == *"gh event listen"* && "$reason" == *"background"* ]]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (message): got $reason"; fi

garbage="$(printf 'not json' | "$hook")"
if [ "$garbage" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (garbage stdin): got $garbage"; fi

no_python="$(PATH=/nonexistent /bin/bash "$hook" </dev/null)"
if [ "$no_python" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (python missing): got $no_python"; fi

echo "sleep-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
