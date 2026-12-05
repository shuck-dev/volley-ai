#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/battle-reminder.sh"
work="$(mktemp -d)"
passed=0
failed=0

mkdir -p "$work/bin"
printf '#!/usr/bin/env bash\necho 1350\n' > "$work/bin/gh"
chmod +x "$work/bin/gh"
oldpath="$PATH"

# Prints the reminder text, or nothing when the hook stays quiet.
run() {
  "$hook" | jq -r '.hookSpecificOutput | select(.hookEventName == "PostToolUse") | .additionalContext // empty' 2>/dev/null
}

payload() {
  local command="$1" response="$2"
  jq -n --arg command "$command" --argjson response "$response" --arg cwd "$work" \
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
expect "piped, number from gh pr view" "PR #1350" "$(payload 'gh pr create --draft --title "feat: x" | tail -1' "$none" | run)"
expect "chained after push" "PR #1348" "$(payload 'git push -u origin HEAD && gh pr create --draft' "$url" | run)"
expect "string response" "PR #1348" "$(payload 'gh pr create --draft' '"https://github.com/shuck-dev/volley/pull/1348"' | run)"
expect "reminder names the battle skill" "battle skill" "$(payload 'gh pr create --draft' "$url" | run)"

export PATH="$work/nogh:/usr/bin:/bin"
expect "no gh, falls back to wording" "the PR just opened" "$(payload 'gh pr create --draft | tail -1' "$none" | run)"
export PATH="$work/bin:$oldpath"

expect "failed create (is_error)" "" "$(payload 'gh pr create --draft' '{"is_error": true, "stdout": "boom"}' | run)"
expect "failed create (exit code)" "" "$(payload 'gh pr create --draft' '{"exit_code": 1, "stdout": ""}' | run)"
expect "other gh command" "" "$(payload 'gh pr view 5' "$url" | run)"
expect "echoing the words" "" "$(payload 'echo "gh pr create"' "$url" | run)"
expect "grep for the words" "" "$(payload 'grep -rn "gh pr create" docs' "$url" | run)"
expect "not a bash call" "" "$(jq -n '{tool_name: "Read", tool_input: {command: "gh pr create"}}' | run)"
expect "unparseable input" "" "$(printf 'not json' | run)"

find "$work" -type f -delete
find "$work" -depth -type d -empty -delete
echo "battle-reminder hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
