#!/usr/bin/env bash
# Keeps the pr skill fresh at the moment a PR title or body is written.
# Label, reviewer and ready-state edits pass: they carry no prose.

set -uo pipefail

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)"
stamp="${VOLLEY_PR_SKILL_STAMP:-${XDG_RUNTIME_DIR:-/tmp}/volley-pr-skill.stamp}"

allow() { echo '{}'; exit 0; }

case "$tool_name" in
  Skill)
    skill="$(jq -r '.tool_input.skill // empty' <<<"$input" 2>/dev/null)"
    [ "$skill" = "pr" ] && touch "$stamp"
    allow
    ;;
  Bash) ;;
  *) allow ;;
esac

command="$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)"
[ -n "$command" ] || allow

# Each check reads only the gh command's own segment, up to the next semicolon, ampersand or pipe.
if ! echo "$command" | grep -qE 'gh[[:space:]]+pr[[:space:]]+create([[:space:]]|$)' \
  && ! echo "$command" | grep -qE 'gh[[:space:]]+pr[[:space:]]+edit[^;&|]*[[:space:]](--title|--body|--body-file|-t|-b|-F)([[:space:]=]|$)'; then
  allow
fi

if [ -n "$(find "$stamp" -mmin -15 2>/dev/null)" ]; then
  allow
fi

jq -n '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: "Writing a PR title or body: load the pr skill first (Skill tool, skill \"pr\") and write the title and body from it, then retry. A copy read earlier in the session does not count; the skill must load within the last 15 minutes."
  }
}'
