#!/usr/bin/env bash
# After a successful `gh pr create`, tells the dispatcher to battle the PR before the turn ends.
# Never blocks: any parse failure or unrelated command emits nothing.

set -uo pipefail

input="$(cat)"

quiet() { exit 0; }

[ "$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)" = "Bash" ] || quiet

command="$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)"

# gh must sit where a command starts, so `echo "gh pr create"` or `grep` for it stays quiet.
[[ "$command" =~ (^|[\;\&\|\(]|$'\n')[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*gh[[:space:]]+pr[[:space:]]+create([[:space:]]|$) ]] || quiet

failed="$(jq -r '(.tool_response | objects | (.is_error == true or ((.exit_code // .exitCode // 0) != 0))) // false' <<<"$input" 2>/dev/null)"
[ "$failed" = "true" ] && quiet

number="$(jq -r '.tool_response | tojson' <<<"$input" 2>/dev/null \
  | grep -oE 'github\.com/[^/"[:space:]]+/[^/"[:space:]]+/pull/[0-9]+' | tail -1 | grep -oE '[0-9]+$')"

if [ -z "$number" ]; then
  cwd="$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)"
  head=""
  repo=""

  # Only the create's own --head/-H names a branch; the payload cwd is the session's, not where the command ran.
  if [[ "$command" =~ (--head|-H)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    head="${BASH_REMATCH[2]#*:}"
  fi

  if [[ "$command" =~ (--repo|-R)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    repo="${BASH_REMATCH[2]}"
  fi

  if [ -n "$head" ] && [ -n "$cwd" ] && [ -d "$cwd" ]; then
    number="$(cd "$cwd" && timeout 5 gh pr list ${repo:+-R "$repo"} --head "$head" --state open --json number -q '.[0].number' 2>/dev/null)"
  fi
fi

if [[ "$number" =~ ^[0-9]+$ ]]; then
  subject="PR #$number"
else
  subject="the PR just opened"
fi

jq -n --arg subject "$subject" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: ("battle-reminder: " + $subject + " was just opened. Load the battle skill and battle it now, before ending the turn. A main PR gets its path-matched reviewers; an off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer, the best path-matched one, code-quality when nothing narrower fits.")
  }
}'
