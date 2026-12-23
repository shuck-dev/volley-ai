#!/usr/bin/env bash
# After a successful bot-review APPROVE, removes each approved PR's clean worktree to free its branch.
# Never blocks: a parse failure, an unrelated command or a failed removal emits at most a report line.
# Keep plugins/approve-cleanup.js in step.

set -uo pipefail

input="$(cat)"

quiet() { exit 0; }

[ "$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)" = "Bash" ] || quiet

command="$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)"

# Nearly every Bash call ends here, so Python only starts for one that names the workflow.
[[ "$command" == *bot-review.yml* ]] || quiet

# The parser reads each run in the command on its own, so one run's event never meets another's PR.
pr_numbers="$(python3 "$(dirname "$0")/approve-targets.py" <<<"$command")" || quiet

[ -n "$pr_numbers" ] || quiet

failed="$(jq -r '(.tool_response | objects | (.is_error == true or ((.exit_code // .exitCode // 0) != 0))) // false' <<<"$input" 2>/dev/null)"
[ "$failed" = "true" ] && quiet

context=""

while read -r pr_number; do
  report="$("$(dirname "$0")/../scripts/pr/remove-pr-worktree.sh" "$pr_number" 2>&1 </dev/null)"
  context+="approve-cleanup: PR #$pr_number approved."$'\n'"$report"$'\n'
done <<<"$pr_numbers"

jq -n --arg context "${context%$'\n'}" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: $context
  }
}'
