#!/usr/bin/env bash
# After a failed Bash command whose output shows a tripped limit or a failed check, points at the rule that asks for the cause first.
# Never blocks: any parse failure, a command that exited cleanly or one matching nothing emits nothing.

set -uo pipefail

RULE_FILE="/home/josh/gamedev/volley-ai/trunk_dev_cycle/feedback_a_tripped_limit_names_its_cause.md"

# A gdlint code names its rule in parentheses.
GDLINT_RULE_PATTERN='\((max-returns|max-file-lines|max-public-methods|function-arguments-number|max-line-length)\)'

# A watch-ci.sh line is `<check>=<conclusion>`, and it exits nonzero on every conclusion but success, neutral and skipped.
CI_FAILURE_PATTERN='^[^=]+=(failure|timed_out|cancelled|action_required|startup_failure|stale)$'

# Lefthook prints a failed step as `🥊 name` at the start of a line, while its banner puts the same glyph after a box border.
LEFTHOOK_FAILURE_PATTERN='^🥊 [^ ]'

input="$(cat)"

quiet() { exit 0; }

[ "$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)" = "Bash" ] || quiet

# A command that exits nonzero reaches PostToolUseFailure with its output in `error`, and a clean exit never reaches this hook.
output="$(jq -r '.error // empty | strings' <<<"$input" 2>/dev/null)"

[ -n "$output" ] || quiet

grep -qE -e "$GDLINT_RULE_PATTERN" -e "$CI_FAILURE_PATTERN" -e "$LEFTHOOK_FAILURE_PATTERN" <<<"$output" || quiet

jq -n --arg rule "$RULE_FILE" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUseFailure",
    additionalContext: ("limit-cause-reminder: that failure shows a tripped limit or a failed check. Before the minimal fix, read " + $rule + ", then name what caused the trip and whether a greater problem sits under it. A structural suggestion declined earlier in the same code gets re-weighed first.")
  }
}'
