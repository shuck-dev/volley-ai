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
  expect "reminder names rule file when gdlint reports $rule_name" "$rule_file_name" "$(failure_payload "scripts/core/ball.gd:12: Error: Function has too many (${rule_name})" | run)"
done

echo "--- CI watch lines"
expect "reminder names rule file when CI check fails" "$rule_file_name" "$(failure_payload $'sha=abc1234\nlint=success\ngut=failure\nmergeable=MERGEABLE' | run)"
expect "reminder names rule file when failed check name has spaces" "$rule_file_name" "$(failure_payload $'Test / GUT suite=failure' | run)"
expect "reminder names rule file when CI check is cancelled" "$rule_file_name" "$(failure_payload $'gut=cancelled' | run)"
expect "reminder names rule file when CI check fails at startup" "$rule_file_name" "$(failure_payload $'gut=startup_failure' | run)"
expect "reminder names rule file when CI check times out" "$rule_file_name" "$(failure_payload $'gut=timed_out' | run)"
expect "reminder stays quiet when failing run has only green checks" "" "$(failure_payload $'sha=abc1234\nlint=success\ngut=success\nmergeable=CONFLICTING' | run)"
expect "reminder stays quiet when checks are skipped and neutral" "" "$(failure_payload $'docs=skipped\nlabel=neutral' | run)"
expect "reminder stays quiet when failure word is mid line" "" "$(failure_payload 'the build=failure case is documented in the README' | run)"
expect "reminder stays quiet when failure has trailing text" "" "$(failure_payload 'gut=failure_count_is_zero' | run)"

echo "--- lefthook"
expect "reminder names rule file when lefthook step fails" "$rule_file_name" "$(failure_payload $'oops\n\nexit status 1summary: (done in 0.00 seconds)\n🥊 bad (0.00 seconds)' | run)"
expect "reminder names rule file when lefthook step fails after passing step" "$rule_file_name" "$(failure_payload $'✔️ good (0.00 seconds)\n🥊 bad (0.00 seconds)' | run)"
expect "reminder stays quiet when lefthook banner has no failed step" "" "$(failure_payload $'╭──────────────────────────────────────╮\n│ 🥊 lefthook v2.1.6  hook: pre-commit │\n╰──────────────────────────────────────╯\n✔️ good (0.00 seconds)' | run)"
expect "reminder stays quiet when lefthook steps all pass" "" "$(failure_payload $'summary: (done in 0.00 seconds)\n✔️ good (0.00 seconds)' | run)"

echo "--- quiet otherwise"
expect "reminder stays quiet when failure matches no limit" "" "$(failure_payload 'fatal: not a git repository' | run)"
expect "reminder stays quiet when error is cap hook text" "" "$(failure_payload 'Issue body is 912 chars; the cap is 600.' | run)"
expect "reminder stays quiet when rule name has no parentheses" "" "$(failure_payload 'max-returns is set to 6 in gdlintrc' | run)"
expect "reminder stays quiet when error is empty" "" "$(failure_payload '' | run)"
expect "reminder stays quiet when tool is not Bash" "" "$(jq -n '{hook_event_name: "PostToolUseFailure", tool_name: "Read", error: "x (max-returns)"}' | run)"
expect "reminder stays quiet when command exits 0" "" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_response: {stdout: "x (max-returns)\ngut=failure"}}' | run)"
expect "reminder stays quiet when error field is missing" "" "$(jq -n '{hook_event_name: "PostToolUseFailure", tool_name: "Bash"}' | run)"
expect "reminder stays quiet when input is unparsable" "" "$(echo 'not json' | run)"

echo "--- reminder shape"
expect "reminder reports PostToolUseFailure event name" "PostToolUseFailure" "$(failure_payload 'x (max-returns)' | "$hook" | jq -r '.hookSpecificOutput.hookEventName')"
expect "reminder names rule file by absolute path" "/home/josh/gamedev/volley-ai/trunk_dev_cycle/$rule_file_name" "$(failure_payload 'x (max-returns)' | run)"
expect "reminder asks for cause and greater problem" "whether a greater problem sits under it" "$(failure_payload 'x (max-returns)' | run)"
expect "reminder says to weigh declined suggestion again" "declined earlier in the same code gets re-weighed first" "$(failure_payload 'x (max-returns)' | run)"
expect "reminder never blocks" "" "$(failure_payload 'x (max-returns)' | "$hook" | jq -r '.decision // .hookSpecificOutput.permissionDecision // empty')"

echo
echo "passed: $passed, failed: $failed"
[ "$failed" -eq 0 ]
