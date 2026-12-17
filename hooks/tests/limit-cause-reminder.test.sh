#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/limit-cause-reminder.sh"
passed=0
failed=0

# Prints the reminder text, or nothing when the hook stays quiet.
run() {
  "$hook" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null
}

# A clean exit reaches PostToolUse with the output in tool_response.
success_payload() {
  jq -n --arg stdout "$1" --arg tool "${2:-Bash}" \
    '{hook_event_name: "PostToolUse", tool_name: $tool, tool_input: {command: "x"}, tool_response: {stdout: $stdout, stderr: "", interrupted: false}}'
}

# A nonzero exit reaches PostToolUseFailure with the output in error.
failure_payload() {
  jq -n --arg error "Exit code 1
$1" \
    '{hook_event_name: "PostToolUseFailure", tool_name: "Bash", tool_input: {command: "x"}, error: $error}'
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

rule="feedback_a_tripped_limit_names_its_cause.md"

echo "--- gdlint rules fire"

for rule_name in max-returns max-file-lines max-public-methods function-arguments-number max-line-length; do
  expect "gdlint $rule_name" "$rule" "$(success_payload "scripts/core/ball.gd:12: Error: Function has too many (${rule_name})" | run)"
done
expect "gdlint failure event" "$rule" "$(failure_payload 'ball_tracker.gd:401: Error: file too long (max-file-lines)' | run)"

echo "--- cap hooks fire"
expect "issue cap" "$rule" "$(failure_payload 'Issue body is 912 chars; the cap is 600. Cut the body.' | run)"
expect "comment cap" "$rule" "$(success_payload 'Comment body is 301 chars; the cap is 300.' | run)"

echo "--- CI watch lines"
expect "check failure" "$rule" "$(success_payload $'sha=abc1234\nlint=success\ngut=failure\nmergeable=MERGEABLE' | run)"
expect "check name with spaces" "$rule" "$(success_payload $'Test / GUT suite=failure' | run)"
expect "timed out check" "$rule" "$(success_payload $'gut=timed_out' | run)"
expect "check failure in failure event" "$rule" "$(failure_payload $'lint=success\ngut=failure' | run)"
expect "all checks green" "" "$(success_payload $'sha=abc1234\nlint=success\ngut=success\nmergeable=MERGEABLE' | run)"
expect "skipped and neutral checks" "" "$(success_payload $'docs=skipped\nlabel=neutral' | run)"
expect "failure word mid-line is prose" "" "$(success_payload 'the build=failure case is documented in the README' | run)"
expect "failure with trailing text" "" "$(success_payload 'gut=failure_count_is_zero' | run)"

echo "--- lefthook"
expect "failing step" "$rule" "$(failure_payload $'oops\n\nexit status 1summary: (done in 0.00 seconds)\n🥊 bad (0.00 seconds)' | run)"
expect "failing step after a passing one" "$rule" "$(failure_payload $'✔️ good (0.00 seconds)\n🥊 bad (0.00 seconds)' | run)"
expect "passing run" "" "$(success_payload $'summary: (done in 0.00 seconds)\n✔️ good (0.00 seconds)' | run)"
expect "banner of a passing run" "" "$(success_payload $'╭──────────────────────────────────────╮\n│ 🥊 lefthook v2.1.6  hook: pre-commit │\n╰──────────────────────────────────────╯\n✔️ good (0.00 seconds)' | run)"
expect "skipped steps" "" "$(success_payload $'│  good (skip) no matching staged files' | run)"

echo "--- quiet otherwise"
expect "plain output" "" "$(success_payload 'On branch main' | run)"
expect "gdlint success" "" "$(success_payload 'Success: no problems found' | run)"
expect "rule name without parentheses" "" "$(success_payload 'max-returns is set to 6 in gdlintrc' | run)"
expect "empty output" "" "$(success_payload '' | run)"
expect "other tool with a trip in its output" "" "$(success_payload 'x (max-returns)' Read | run)"
expect "string response" "$rule" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_response: "gut=failure"}' | run)"
expect "no response" "" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash"}' | run)"
expect "unparsable input" "" "$(echo 'not json' | run)"

echo "--- reminder shape"
expect "post event name" "PostToolUse" "$(success_payload 'x (max-returns)' | "$hook" | jq -r '.hookSpecificOutput.hookEventName')"
expect "failure event name" "PostToolUseFailure" "$(failure_payload 'x (max-returns)' | "$hook" | jq -r '.hookSpecificOutput.hookEventName')"
expect "names the rule path" "/home/josh/gamedev/volley-ai/trunk_dev_cycle/$rule" "$(success_payload 'x (max-returns)' | run)"
expect "asks for the cause and the greater problem" "whether a greater problem sits under it" "$(success_payload 'x (max-returns)' | run)"
expect "declined suggestion re-weighed" "declined earlier in the same code gets re-weighed first" "$(success_payload 'x (max-returns)' | run)"
expect "never blocks" "" "$(success_payload 'x (max-returns)' | "$hook" | jq -r '.decision // .hookSpecificOutput.permissionDecision // empty')"

echo
echo "passed: $passed, failed: $failed"
[ "$failed" -eq 0 ]
