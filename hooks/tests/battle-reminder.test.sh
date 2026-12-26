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

expect "reminder names PR #1348 when URL is in output" "PR #1348" "$(payload 'gh pr create --draft --title "feat: x"' "$url" | run)"
expect "reminder names PR when title starts with test:" "PR #" "$(payload 'gh pr create --draft --title "test: x"' "$url" | run)"
expect "reminder names PR #1350 from --head when create is piped" "PR #1350" "$(payload 'gh pr create --draft --head feature/1-x | tail -1' "$none" | run)"
expect "reminder gives no PR number when piped create has no --head" "the PR just opened" "$(payload 'gh pr create --draft --title "feat: x" | tail -1' "$none" | run)"
expect "reminder gives no PR number when create follows cd into worktree" "the PR just opened" "$(payload 'cd /tmp/some-worktree && gh pr create --draft | tail -1' "$none" | run)"
expect "reminder names PR #1350 when create takes -R and --head" "PR #1350" "$(payload 'gh pr create -R shuck-dev/volley --head feature/1-x | tail -1' "$none" | run)"
expect "reminder names PR #1348 when create follows push" "PR #1348" "$(payload 'git push -u origin HEAD && gh pr create --draft' "$url" | run)"
expect "reminder names PR #1348 when response is string" "PR #1348" "$(payload 'gh pr create --draft' '"https://github.com/shuck-dev/volley/pull/1348"' | run)"
expect "reminder names battle skill when create succeeds" "battle skill" "$(payload 'gh pr create --draft' "$url" | run)"
expect "reminder gives one reviewer to off-stream PR when create succeeds" "off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer" "$(payload 'gh pr create --draft' "$url" | run)"

repo="$work/merged"
expect "reminder gives no PR number when current branch PR is merged" "the PR just opened" "$(payload 'gh pr create --draft | tail -1' "$none" | run)"
repo="$work"
expect "reminder names PR #1360 when --head differs from session branch" "PR #1360" "$(payload 'gh pr create --draft --head other/branch | tail -1' "$none" | run)"
expect "reminder names PR #1360 when -H has owner prefix" "PR #1360" "$(payload 'gh pr create --draft -H me:other/branch | tail -1' "$none" | run)"

export PATH="$work/nogh:/usr/bin:/bin"
expect "reminder gives no PR number when gh is missing" "the PR just opened" "$(payload 'gh pr create --draft | tail -1' "$none" | run)"
export PATH="$work/bin:$oldpath"

expect "reminder stays quiet when create reports is_error" "" "$(payload 'gh pr create --draft' '{"is_error": true, "stdout": "boom"}' | run)"
expect "reminder stays quiet when create exits 1" "" "$(payload 'gh pr create --draft' '{"exit_code": 1, "stdout": ""}' | run)"
expect "reminder stays quiet when gh command is another one" "" "$(payload 'gh pr view 5' "$url" | run)"
expect "reminder stays quiet when command echoes gh pr create" "" "$(payload 'echo "gh pr create"' "$url" | run)"
expect "reminder stays quiet when command greps for gh pr create" "" "$(payload 'grep -rn "gh pr create" docs' "$url" | run)"
heredoc=$'cat > /tmp/t.sh <<\'EOF\'\ngh pr create --draft\nEOF\nbash /tmp/t.sh'
expect "reminder stays quiet when heredoc body holds gh pr create" "" "$(payload "$heredoc" "$url" | run)"
expect "reminder stays quiet when indented heredoc body holds gh pr create" "" "$(payload $'cat <<-EOF\n\tgh pr create\n\tEOF' "$url" | run)"
expect "reminder stays quiet when multiline quoted string holds gh pr create" "" "$(payload $'printf "%s" "note\ngh pr create --draft"' "$url" | run)"
expect "reminder stays quiet when single quoted string holds gh pr create" "" "$(payload $'echo \'x\ngh pr create\'' "$url" | run)"
expect "reminder names PR #1348 when create follows heredoc" "PR #1348" "$(payload $'cat <<EOF\nhi\nEOF\ngh pr create --draft' "$url" | run)"
expect "reminder names PR #1348 when create is in subshell" "PR #1348" "$(payload '(cd x && gh pr create --draft)' "$url" | run)"
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
expect "reminder names PR #1348 when create is in command substitution" "PR #1348" "$(payload 'out=$(gh pr create --draft)' "$url" | run)"
expect "reminder names PR #1348 when body quotes gh pr create" "PR #1348" "$(payload 'gh pr create --draft --body "see gh pr create docs"' "$url" | run)"
expect "reminder stays quiet when failed create prints no URL" "" "$(payload 'git push && gh pr create --draft' '{"exit_code": 1, "stdout": "", "stderr": "GraphQL: error"}' | run)"
expect "reminder stays quiet when tool is not Bash" "" "$(jq -n '{tool_name: "Read", tool_input: {command: "gh pr create"}}' | run)"
expect "reminder stays quiet when input is unparsable" "" "$(printf 'not json' | run)"

find "$work" -type f -delete
find "$work" -depth -type d -empty -delete
echo "battle-reminder hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
