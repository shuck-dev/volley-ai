#!/usr/bin/env bash
# After a Bash command whose output shows a tripped limit or a failed check, points at the rule that asks for the cause first.
# Never blocks: any parse failure, a passing run or an unrelated command emits nothing.

set -uo pipefail

RULE_FILE="/home/josh/gamedev/volley-ai/trunk_dev_cycle/feedback_a_tripped_limit_names_its_cause.md"

# A gdlint code names its rule in parentheses, and a cap hook states its own cap.
LINT_AND_CAP_PATTERN='\((max-returns|max-file-lines|max-public-methods|function-arguments-number|max-line-length)\)|is [0-9]+ chars; the cap is'

# A watch-ci.sh line is `<check>=<conclusion>`, so only a whole line ending in a bad conclusion counts.
CI_FAILURE_PATTERN='^[^=]+=(failure|timed_out)$'

# Lefthook prints a failed step as `🥊 name` at the start of a line, while its banner puts the same glyph after a box border.
LEFTHOOK_FAILURE_PATTERN='^🥊 [^ ]'

input="$(cat)"

quiet() { exit 0; }

[ "$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)" = "Bash" ] || quiet

# A command that exits nonzero reaches PostToolUseFailure with its output in `error`, a clean exit reaches PostToolUse with it in `tool_response`.
output="$(jq -r '[.tool_response?, .error?] | [.. | strings] | join("\n")' <<<"$input" 2>/dev/null)"

[ -n "$output" ] || quiet

matches=false

if grep -qE -e "$LINT_AND_CAP_PATTERN" -e "$CI_FAILURE_PATTERN" -e "$LEFTHOOK_FAILURE_PATTERN" <<<"$output"; then
  matches=true
fi

[ "$matches" = "true" ] || quiet

event="$(jq -r '.hook_event_name // "PostToolUse"' <<<"$input" 2>/dev/null)"

jq -n --arg event "$event" --arg rule "$RULE_FILE" '{
  hookSpecificOutput: {
    hookEventName: $event,
    additionalContext: ("limit-cause-reminder: that output shows a tripped limit or a failed check. Before the minimal fix, read " + $rule + ", then name what caused the trip and whether a greater problem sits under it. A structural suggestion declined earlier in the same code gets re-weighed first.")
  }
}'
