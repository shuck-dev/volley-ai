#!/usr/bin/env bash
# A command that runs sleep is denied. The word in a path, an argument or a quoted string passes.
# shellcheck disable=SC2016
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/sleep-guard.py"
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

expect deny "guard denies bare sleep" 'sleep 5'
expect deny "guard denies sleep when duration is fractional" 'sleep 0.5'
expect deny "guard denies sleep when gh command follows" 'sleep 15; gh pr view 1654 --json mergeable'
expect deny "guard denies sleep when chained after &&" 'git push && sleep 20 && gh pr checks 1654'
expect deny "guard denies sleep when chained after ||" 'gh pr view 1 || sleep 3'
expect deny "guard denies sleep when after pipe" 'echo x | sleep 2'
expect deny "guard denies sleep when on later line" $'git fetch\nsleep 5\ngh pr view 1'
expect deny "guard denies sleep when inside command substitution" 'echo $(sleep 1; date)'
expect deny "guard denies sleep when inside backticks" 'echo `sleep 1`'
expect deny "guard denies sleep when inside double quoted substitution" 'echo "$(sleep 1)"'
expect deny "guard denies sleep when inside extglob substitution" $'shopt -s extglob\necho @($(sleep 1))'
expect deny "guard denies sleep when inside while loop body" 'while ! gh pr checks 1; do sleep 10; done'
expect deny "guard denies sleep when inside until loop body" 'until gh pr view 1; do sleep 2; done'
expect deny "guard denies sleep when inside for loop body" 'for i in 1 2 3; do sleep 1; done'
expect deny "guard denies sleep when inside multiline loop body" $'while true; do\n  gh pr view 1\n  sleep 5\ndone'
expect deny "guard denies sleep when inside if branch" 'if true; then sleep 1; fi'
expect deny "guard denies sleep when inside subshell" '(sleep 3; echo done)'
expect deny "guard denies sleep when inside brace group" '{ sleep 3; echo done; }'
expect deny "guard denies sleep when run in background" 'sleep 30 &'
expect deny "guard denies sleep when called by absolute path" '/usr/bin/sleep 5'
expect deny "guard denies sleep when environment assignment comes first" 'TZ=UTC sleep 5'
expect deny "guard denies sleep when wrapped in timeout" 'timeout 60 sleep 30'
expect deny "guard denies sleep when wrapped in nohup" 'nohup sleep 30'
expect deny "guard denies sleep when inside bash -c" "bash -c 'sleep 5'"
expect deny "guard denies sleep when inside loop passed to bash -c" "bash -c 'while true; do sleep 1; done'"
expect deny "guard denies sleep when time comes first" 'time sleep 1'
expect deny "guard denies sleep when wrapped in command" 'command sleep 5'
expect deny "guard denies sleep when duration has unit suffix" 'sleep 1m'
expect deny "guard denies sleep when duration is infinity" 'sleep infinity'
expect deny "guard denies sleep when wrapped in sudo" 'sudo sleep 5'
expect deny "guard denies sleep when sudo flag takes value" 'sudo -u root sleep 5'
expect deny "guard denies sleep when wrapped in command -p" 'command -p sleep 5'
expect deny "guard denies sleep when wrapped in command --" 'command -- sleep 5'
expect deny "guard denies sleep when chained with ; after command -v lookup" 'command -v sleep; sleep 5'
expect deny "guard denies sleep when chained with && after command -v lookup" 'command -v sleep && sleep 5'
expect deny "guard denies sleep when piped after command -v lookup" 'command -v sleep | sleep 5'
expect deny "guard denies sleep when substituted into command -v lookup" 'command -v sleep $(sleep 5)'
expect deny "guard denies sleep when bash -c runs lookup then sleep" "bash -c 'command -v sleep; sleep 1'"
expect deny "guard denies sleep when -v follows command name" 'command sleep 5 -v'
expect deny "guard denies sleep when --verbose follows command name" 'command sleep 5 --verbose'
expect deny "guard denies sleep when command -p has later -v" 'command -p sleep 5 -v'
expect deny "guard denies sleep when wrapped in command --version" 'command --version sleep 5'

expect allow "guard allows command -v lookup" 'command -v sleep'
expect allow "guard allows command -V lookup" 'command -V sleep'
expect allow "guard allows command -v lookup when in chain" 'command -v sleep >/dev/null && echo yes'
expect allow "guard allows command -v lookup when double dash follows" 'command -v -- sleep'
expect allow "guard allows command -pv lookup" 'command -pv sleep'
expect allow "guard allows command -v lookup when assignment comes first" 'x=1 command -v sleep'
expect allow "guard allows command -v lookup when inside bash -c" "bash -c 'command -v sleep'"
expect allow "guard allows which lookup" 'which sleep'
expect allow "guard allows type lookup" 'type sleep'
expect allow "guard allows path when it ends in /sleep" 'ls /home/x/sleep'
expect allow "guard allows path when directory is named sleep" 'ls scratchpads/sleep/'
expect allow "guard allows path argument that holds sleep" 'cat scratchpads/sleep/notes.md'
expect allow "guard allows word sleeper" 'echo sleeper'
expect allow "guard allows command named sleeper" 'sleeper --now'
expect allow "guard allows command named sleepy" 'sleepy 5'
expect allow "guard allows grep for sleep" 'grep sleep file'
expect allow "guard allows grep -rn for sleep" 'grep -rn sleep scripts/ | head'
expect allow "guard allows sleep when it is flag value" 'foo --mode sleep'
expect allow "guard allows sleep when it is flag name" 'foo --sleep 5'
expect allow "guard allows sleep when inside git commit message" 'git commit -m "fix: drop the sleep from the poll"'
expect allow "guard allows sleep when single quoted" "echo 'sleep 5; sleep 6'"
expect allow "guard allows sleep when inside double quoted chain" 'echo "a; sleep 5"'
expect allow "guard allows sleep when inside comment" $'git status # no sleep here\n'
expect allow "guard allows sleep when inside heredoc body" $'git commit -m "$(cat <<\'EOF\'\nfix: x\n\nsleep 5\nEOF\n)"'
expect allow "guard allows variable named sleep" 'sleep=5; echo $sleep'
expect allow "guard allows sleep when it is grep pattern after pipe" 'cat f | grep sleep'
expect allow "guard allows watch-ci call" 'scripts/pr/watch-ci.sh 1654 abc123'
expect allow "guard allows gh event listen" 'gh event listen --repo a/b'
expect allow "guard allows empty command" ''
expect allow "guard allows command when quote is unbalanced" "echo 'unterminated sleep 5"

# Known gaps, listed in hooks/README.md. Flip a row to deny when the guard learns the form.
expect allow "guard allows sleep when wrapped in setsid, known gap" 'setsid sleep 5'
expect allow "guard allows sleep when run by xargs, known gap" 'echo 5 | xargs sleep'
expect allow "guard allows sleep when run by eval, known gap" 'eval "sleep 5"'
expect allow "guard allows sleep when piped into bash, known gap" 'echo sleep 5 | bash'
expect allow "guard allows sleep when fed to bash by here-string, known gap" 'bash <<< "sleep 5"'
expect allow "guard allows python time.sleep call, known gap" 'python3 -c "import time; time.sleep(5)"'

not_bash="$(jq -n '{tool_name: "Read", tool_input: {command: "sleep 5"}}' | "$hook")"
if [ "$not_bash" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (guard returns empty object when tool is not Bash): got $not_bash"; fi

reason="$(jq -n '{tool_name: "Bash", tool_input: {command: "sleep 5"}}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason')"
if [[ "$reason" == *"watch-ci.sh <pr> <sha>"* && "$reason" == *"watch-merge.sh"* && "$reason" == *"gh event listen"* && "$reason" == *"background"* ]]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (guard names watch scripts, event listener and background run in deny reason): got $reason"; fi

garbage="$(printf 'not json' | "$hook")"
if [ "$garbage" = '{}' ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (guard returns empty object when stdin is not JSON): got $garbage"; fi

echo "sleep-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
