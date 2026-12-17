#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/limit-cause-reminder.sh"
passed=0
failed=0

# Prints the reminder text, or nothing when the hook stays quiet.
run() {
  "$hook" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null
}

# Only a nonzero exit reaches the hook, as PostToolUseFailure with the output in error.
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

rule_file_name="feedback_a_tripped_limit_names_its_cause.md"

echo "--- gdlint rules fire"

for rule_name in max-returns max-file-lines max-public-methods function-arguments-number max-line-length; do
  expect "gdlint $rule_name" "$rule_file_name" "$(failure_payload "scripts/core/ball.gd:12: Error: Function has too many (${rule_name})" | run)"
done

echo "--- CI watch lines"
expect "check failure" "$rule_file_name" "$(failure_payload $'sha=abc1234\nlint=success\ngut=failure\nmergeable=MERGEABLE' | run)"
expect "check name with spaces" "$rule_file_name" "$(failure_payload $'Test / GUT suite=failure' | run)"
expect "cancelled check" "$rule_file_name" "$(failure_payload $'gut=cancelled' | run)"
expect "startup failure check" "$rule_file_name" "$(failure_payload $'gut=startup_failure' | run)"
expect "timed out check" "$rule_file_name" "$(failure_payload $'gut=timed_out' | run)"
expect "failing run with only green checks" "" "$(failure_payload $'sha=abc1234\nlint=success\ngut=success\nmergeable=CONFLICTING' | run)"
expect "skipped and neutral checks" "" "$(failure_payload $'docs=skipped\nlabel=neutral' | run)"
expect "failure word mid-line is prose" "" "$(failure_payload 'the build=failure case is documented in the README' | run)"
expect "failure with trailing text" "" "$(failure_payload 'gut=failure_count_is_zero' | run)"

echo "--- lefthook"
expect "failing step" "$rule_file_name" "$(failure_payload $'oops\n\nexit status 1summary: (done in 0.00 seconds)\n🥊 bad (0.00 seconds)' | run)"
expect "failing step after a passing one" "$rule_file_name" "$(failure_payload $'✔️ good (0.00 seconds)\n🥊 bad (0.00 seconds)' | run)"
expect "banner without a failed step" "" "$(failure_payload $'╭──────────────────────────────────────╮\n│ 🥊 lefthook v2.1.6  hook: pre-commit │\n╰──────────────────────────────────────╯\n✔️ good (0.00 seconds)' | run)"
expect "passing steps only" "" "$(failure_payload $'summary: (done in 0.00 seconds)\n✔️ good (0.00 seconds)' | run)"

echo "--- quiet otherwise"
expect "failure matching nothing" "" "$(failure_payload 'fatal: not a git repository' | run)"
expect "cap hook text no longer matches" "" "$(failure_payload 'Issue body is 912 chars; the cap is 600.' | run)"
expect "rule name without parentheses" "" "$(failure_payload 'max-returns is set to 6 in gdlintrc' | run)"
expect "empty error" "" "$(failure_payload '' | run)"
expect "other tool" "" "$(jq -n '{hook_event_name: "PostToolUseFailure", tool_name: "Read", error: "x (max-returns)"}' | run)"
expect "clean exit event carries no error" "" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_response: {stdout: "x (max-returns)\ngut=failure"}}' | run)"
expect "no error field" "" "$(jq -n '{hook_event_name: "PostToolUseFailure", tool_name: "Bash"}' | run)"
expect "unparsable input" "" "$(echo 'not json' | run)"

echo "--- reminder shape"
expect "event name" "PostToolUseFailure" "$(failure_payload 'x (max-returns)' | "$hook" | jq -r '.hookSpecificOutput.hookEventName')"
expect "names the rule path" "/home/josh/gamedev/volley-ai/trunk_dev_cycle/$rule_file_name" "$(failure_payload 'x (max-returns)' | run)"
expect "asks for the cause and the greater problem" "whether a greater problem sits under it" "$(failure_payload 'x (max-returns)' | run)"
expect "declined suggestion re-weighed" "declined earlier in the same code gets re-weighed first" "$(failure_payload 'x (max-returns)' | run)"
expect "never blocks" "" "$(failure_payload 'x (max-returns)' | "$hook" | jq -r '.decision // .hookSpecificOutput.permissionDecision // empty')"

echo
echo "passed: $passed, failed: $failed"
[ "$failed" -eq 0 ]
