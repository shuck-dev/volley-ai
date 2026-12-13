#!/usr/bin/env bash
# Output-length caps on Linear bodies, synthesis verdicts and reviewer inline comments.
# State-only saves (field absent) pass.
#
# PostToolUse on save_issue re-checks the saved description, since an edit sent as
# `patch` carries no full body for the pre-check to measure. The edit has already
# landed by then, so the hook blocks with an instruction to cut the body back.

set -uo pipefail

ISSUE_CAP=600
COMMENT_CAP=300
SYNTH_CAP=300
INLINE_CAP=300

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input")"
event_name="$(jq -r '.hook_event_name // "PreToolUse"' <<<"$input")"

if [ "$event_name" = "PostToolUse" ]; then
  [ "$tool_name" = "mcp__linear__save_issue" ] || { echo '{}'; exit 0; }
  # Only a body edit (description or patch) is measured; a state-only save passes.
  jq -e '.tool_input | (.description // .patch) != null' <<<"$input" >/dev/null 2>&1 || { echo '{}'; exit 0; }
  # The saved issue's description: on an object in the response, or inside a JSON
  # text block. The first match in document order is the issue's own.
  saved="$(jq -r '
    .tool_response as $response
    | first(
        ($response | .. | objects | .description? | strings),
        ($response | .. | strings | (try fromjson catch empty) | .. | objects | .description? | strings)
      ) // empty
  ' <<<"$input" 2>/dev/null || true)"
  len=${#saved}

  if [ -n "$saved" ] && [ "$len" -gt "$ISSUE_CAP" ]; then
    jq -n --arg reason "The saved issue body is now ${len} chars; the cap is ${ISSUE_CAP}, and a patch is bound by it too. The edit already landed: cut the body back to ${ISSUE_CAP} now with a save_issue that sends the full description. Never route the overflow into a comment or a second ticket." '{
      decision: "block",
      reason: $reason,
      hookSpecificOutput: { hookEventName: "PostToolUse", additionalContext: $reason }
    }'

    exit 0
  fi
  echo '{}'

  exit 0
fi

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

case "$tool_name" in
  mcp__linear__save_issue)
    description="$(jq -r '.tool_input.description // empty' <<<"$input")"
    len=${#description}

    if [ -n "$description" ] && [ "$len" -gt "$ISSUE_CAP" ]; then
      deny "Issue body is ${len} chars; the cap is ${ISSUE_CAP}. Cut the body to the ask and its criteria; genuine design depth goes in the linked doc or a Linear document, and build details drop. Never route the overflow into a comment or a second ticket."
    fi
    allow
    ;;
  mcp__linear__save_comment)
    body="$(jq -r '.tool_input.body // empty' <<<"$input")"
    len=${#body}

    if [ -n "$body" ] && [ "$len" -gt "$COMMENT_CAP" ]; then
      deny "Comment body is ${len} chars; the cap is ${COMMENT_CAP}. Collapse to the clause that matters; push depth into the issue body, the linked doc, or the git log."
    fi
    allow
    ;;
  Bash)
    cmd="$(jq -r '.tool_input.command // empty' <<<"$input")"
    [ -n "$cmd" ] || allow

    # synthesis-body-cap: gated to bot-review.yml, the -f body=... value.
    if echo "$cmd" | grep -qF 'bot-review.yml'; then
      body_val="$(echo "$cmd" | grep -oP "(?<=-f body=[\"'])[^\"']*(?=[\"'])" | head -1 || true)"
      if [ -n "$body_val" ] && [ "${#body_val}" -gt "$SYNTH_CAP" ]; then
        deny "Synthesis verdict body is ${#body_val} chars; the cap is ${SYNTH_CAP}. Collapse to the resolved-findings clause and the verdict; the inline threads carry the detail."
      fi
    fi

    # reviewer-inline-comment-cap: the worst "body":"..." value is what counts.
    # It applies to a POST to pulls/.../{reviews,comments}.
    if echo "$cmd" | grep -qP 'pulls/[^ ]*/(reviews|comments)' && echo "$cmd" | grep -qE -- '(-X )?POST'; then
      worst=0
      while IFS= read -r bodyval; do
        len=${#bodyval}
        [ "$len" -gt "$worst" ] && worst=$len
      done < <(echo "$cmd" | grep -oP '"body"\s*:\s*"(?:[^"\\]|\\.)*"' | sed -E 's/^"body"\s*:\s*"(.*)"$/\1/')
      if [ "$worst" -gt "$INLINE_CAP" ]; then
        deny "An inline review comment is ${worst} chars; the cap is ${INLINE_CAP}. A finding is one clause: name the concern and the fix, anchored to the line. Push the reasoning into the dispatcher report, not the PR thread."
      fi
    fi
    allow
    ;;
  *)
    allow
    ;;
esac
