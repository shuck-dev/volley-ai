#!/usr/bin/env bash
# Keeps verdict bodies off the PR conversation tab, the self-approval trap.
# A verdict belongs in inline diff-line comments.

set -uo pipefail

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input")"

allow() { echo '{}'; exit 0; }
deny() {
  local reason="$1"
  jq -n --arg reason "$reason" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'

  exit 0
}

[ "$tool_name" = "Bash" ] || allow

command="$(jq -r '.tool_input.command // empty' <<<"$input")"
[ -n "$command" ] || allow

# Case 1 is a non-empty body on a review submitted with --comment.
if echo "$command" | grep -qE '(^|[;&|[:space:]])gh[[:space:]]+pr[[:space:]]+review([[:space:]]|$)'; then
  has_comment=false
  has_body=false
  echo "$command" | grep -qE -- '--comment([[:space:]]|$)' && has_comment=true
  echo "$command" | grep -qE -- '--body([[:space:]]|=)' && has_body=true

  if $has_comment && $has_body; then
    body_value="$(echo "$command" | grep -oP -- '--body(=\S+|\s+\S+)' | head -1 | sed -E 's/^--body[= ]//')"

    if [ -n "$body_value" ] && [ "$body_value" != '""' ] && [ "$body_value" != "''" ]; then
      deny "gh pr review --comment --body posts a COMMENTED verdict to the conversation tab. This is banned (reviewers skill: self-approval trap). On approve, report only to the dispatcher; on block, use the gh api reviews subresource with inline line comments, not --body."
    fi
  fi
fi

# Case 2: gh api path matching pulls/.../reviews sends body via form-flag.
# It carries no comments flag.
if echo "$command" | grep -qP 'gh\s+api\s+.*pulls/[^\s]*/reviews(\s|$)'; then
  has_body_flag=false
  has_comments_flag=false
  echo "$command" | grep -qE '(^|[[:space:]])-f[[:space:]]+body=' && has_body_flag=true
  echo "$command" | grep -qE '(^|[[:space:]])-f[[:space:]]+comments=' && has_comments_flag=true

  if $has_body_flag && ! $has_comments_flag; then
    deny "gh api .../reviews with -f body= but without -f comments= posts a verdict body to the conversation tab. This is banned. Use -f comments= for inline line comments, and include body only when you also provide comments."
  fi
fi

allow
