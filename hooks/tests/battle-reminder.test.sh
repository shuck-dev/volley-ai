#!/usr/bin/env bash
set -uo pipefail

# A commit hook leaves git variables set that would point the scratch repositories at this one.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX

hook="$(cd "$(dirname "$0")/.." && pwd)/battle-reminder.py"
work="$(mktemp -d)"
passed=0
failed=0

mkdir -p "$work/bin"
cat > "$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
# Open PRs by head branch; any other head has none open (its PR merged).
case "$*" in
  *"--state open"*"--head"*|*"--head"*"--state open"*) ;;
  *) echo 1352; exit 0 ;;
esac
case "$*" in
  *"--head feature/1-x "*) echo 1350 ;;
  *"--head other/branch "*) echo 1360 ;;
esac
STUB
chmod +x "$work/bin/gh"
oldpath="$PATH"
git init -q -b feature/1-x "$work"
git init -q -b merged/branch "$work/merged"
repo="$work"

# Prints the reminder text, or nothing when the hook stays quiet.
run() {
  "$hook" | jq -r '.hookSpecificOutput | select(.hookEventName == "PostToolUse") | .additionalContext // empty' 2>/dev/null
}

payload() {
  local command="$1" response="$2"
  jq -n --arg command "$command" --argjson response "$response" --arg cwd "$repo" \
    '{tool_name: "Bash", cwd: $cwd, tool_input: {command: $command}, tool_response: $response}'
}

expect() {
  local label="$1" pattern="$2" got="$3"

  if { [ -z "$pattern" ] && [ -z "$got" ]; } || { [ -n "$pattern" ] && [[ "$got" == *$pattern* ]]; }; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted [$pattern], got [$got]"
  fi
}

url='{"stdout": "https://github.com/shuck-dev/volley/pull/1348\n", "stderr": ""}'
none='{"stdout": "draft\n", "stderr": ""}'

export PATH="$work/bin:$oldpath"

expect "url in output" "PR #1348" "$(payload 'gh pr create --draft --title "feat: x"' "$url" | run)"
expect "test: title still reminds" "PR #" "$(payload 'gh pr create --draft --title "test: x"' "$url" | run)"
expect "piped with --head, number from its open PR" "PR #1350" "$(payload 'gh pr create --draft --head feature/1-x | tail -1' "$none" | run)"
expect "piped, no --head, session branch not guessed" "the PR just opened" "$(payload 'gh pr create --draft --title "feat: x" | tail -1' "$none" | run)"
expect "cd into a worktree, session branch not guessed" "the PR just opened" "$(payload 'cd /tmp/some-worktree && gh pr create --draft | tail -1' "$none" | run)"
expect "-R with --head resolves" "PR #1350" "$(payload 'gh pr create -R shuck-dev/volley --head feature/1-x | tail -1' "$none" | run)"
expect "chained after push" "PR #1348" "$(payload 'git push -u origin HEAD && gh pr create --draft' "$url" | run)"
expect "string response" "PR #1348" "$(payload 'gh pr create --draft' '"https://github.com/shuck-dev/volley/pull/1348"' | run)"
expect "reminder names the battle skill" "battle skill" "$(payload 'gh pr create --draft' "$url" | run)"
expect "off-stream PR gets one reviewer" "off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer" "$(payload 'gh pr create --draft' "$url" | run)"

repo="$work/merged"
expect "merged PR on the current branch ignored" "the PR just opened" "$(payload 'gh pr create --draft | tail -1' "$none" | run)"
repo="$work"
expect "--head honoured over the session branch" "PR #1360" "$(payload 'gh pr create --draft --head other/branch | tail -1' "$none" | run)"
expect "--head owner prefix stripped" "PR #1360" "$(payload 'gh pr create --draft -H me:other/branch | tail -1' "$none" | run)"

export PATH="$work/nogh:/usr/bin:/bin"
expect "no gh, falls back to wording" "the PR just opened" "$(payload 'gh pr create --draft | tail -1' "$none" | run)"
export PATH="$work/bin:$oldpath"

expect "failed create (is_error)" "" "$(payload 'gh pr create --draft' '{"is_error": true, "stdout": "boom"}' | run)"
expect "failed create (exit code)" "" "$(payload 'gh pr create --draft' '{"exit_code": 1, "stdout": ""}' | run)"
expect "other gh command" "" "$(payload 'gh pr view 5' "$url" | run)"
expect "echoing the words" "" "$(payload 'echo "gh pr create"' "$url" | run)"
expect "grep for the words" "" "$(payload 'grep -rn "gh pr create" docs' "$url" | run)"
heredoc=$'cat > /tmp/t.sh <<\'EOF\'\ngh pr create --draft\nEOF\nbash /tmp/t.sh'
expect "heredoc body holding the words" "" "$(payload "$heredoc" "$url" | run)"
expect "indented heredoc body holding the words" "" "$(payload $'cat <<-EOF\n\tgh pr create\n\tEOF' "$url" | run)"
expect "multi-line quoted string holding the words" "" "$(payload $'printf "%s" "note\ngh pr create --draft"' "$url" | run)"
expect "single-quoted string holding the words" "" "$(payload $'echo \'x\ngh pr create\'' "$url" | run)"
expect "create after a heredoc ends" "PR #1348" "$(payload $'cat <<EOF\nhi\nEOF\ngh pr create --draft' "$url" | run)"
expect "create in a subshell" "PR #1348" "$(payload '(cd x && gh pr create --draft)' "$url" | run)"
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
expect "create in a command substitution" "PR #1348" "$(payload 'out=$(gh pr create --draft)' "$url" | run)"
expect "real create with a pull URL" "PR #1348" "$(payload 'gh pr create --draft --body "see gh pr create docs"' "$url" | run)"
expect "failed create, no URL, exit code" "" "$(payload 'git push && gh pr create --draft' '{"exit_code": 1, "stdout": "", "stderr": "GraphQL: error"}' | run)"
expect "not a bash call" "" "$(jq -n '{tool_name: "Read", tool_input: {command: "gh pr create"}}' | run)"
expect "unparsable input" "" "$(printf 'not json' | run)"

find "$work" -type f -delete
find "$work" -depth -type d -empty -delete
echo "battle-reminder hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
