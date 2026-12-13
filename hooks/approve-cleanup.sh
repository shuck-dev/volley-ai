#!/usr/bin/env bash
# After a successful bot-review APPROVE, removes that PR's clean worktree so the branch can be checked out in the main tree.
# Never blocks: a parse failure, an unrelated command or a failed removal emits at most a report line.
# Keep plugins/approve-cleanup.js in step.

set -uo pipefail

input="$(cat)"

quiet() { exit 0; }

[ "$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)" = "Bash" ] || quiet

command="$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)"

# The body is free text that can quote the command, so its value is blanked before the command is read.
without_body="$(sed -E "s/body=(\"[^\"]*\"|'[^']*'|[^[:space:]]*)/body=Q/g" <<<"$command")"

[[ "$without_body" =~ (^|[\;\&\|\(]|$'\n')[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*gh[[:space:]]+workflow[[:space:]]+run[[:space:]]+bot-review\.yml([[:space:]]|$) ]] || quiet
[[ "$without_body" =~ (^|[[:space:]])event=[\"\']?APPROVE([^A-Za-z_]|$) ]] || quiet
[[ "$without_body" =~ (^|[[:space:]])pr=[\"\']?([0-9]+) ]] || quiet
pr_number="${BASH_REMATCH[2]}"

failed="$(jq -r '(.tool_response | objects | (.is_error == true or ((.exit_code // .exitCode // 0) != 0))) // false' <<<"$input" 2>/dev/null)"
[ "$failed" = "true" ] && quiet

report="$("$(dirname "$0")/../scripts/pr/remove-pr-worktree.sh" "$pr_number" 2>&1)"

jq -n --arg report "$report" --arg pr_number "$pr_number" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: ("approve-cleanup: PR #" + $pr_number + " approved.\n" + $report)
  }
}'
