#!/usr/bin/env bash
# Output-length caps on Linear bodies, synthesis verdicts and reviewer inline comments.
# State-only saves (field absent) pass.
#
# PostToolUse on an issue save re-checks the saved description, since a `patch` edit carries no full body to pre-check.
# The edit has landed by then, so the hook blocks with an instruction to cut the body back.
# A save_issue response carries the description.
# A CreateIssue response carries none, but its input held the whole body, which the PreToolUse check already measured.
# An UpdateIssue that edits by `patch` reads the saved description back from Linear, and passes unchecked without LINEAR_API_KEY.

set -uo pipefail

# shellcheck source=hooks/linear-issue.sh
source "$(dirname "${BASH_SOURCE[0]}")/linear-issue.sh"

ISSUE_CAP=600
COMMENT_CAP=300
SYNTH_CAP=300
INLINE_CAP=300

# shellcheck disable=SC2016 # GraphQL variables are not shell expansions.
# Prints an issue's saved description, read from Linear.
# Returns non-zero when it cannot be read.
fetch_description() {
  local data

  [ -n "${LINEAR_API_KEY:-}" ] && [ -n "$1" ] || return 1
  data="$(graphql 'query($id: String!) { issue(id: $id) { description } }' "$(jq -n --arg id "$1" '{id: $id}')")" || return 1
  jq -r '.issue.description // empty' <<<"$data"
}

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input")"
event_name="$(jq -r '.hook_event_name // "PreToolUse"' <<<"$input")"

if [ "$event_name" = "PostToolUse" ]; then
  is_issue_save_tool "$tool_name" || { echo '{}'; exit 0; }
  # Only a body edit (description or patch) is measured, so a state-only save passes.
  jq -e '.tool_input | (.description // .patch) != null' <<<"$input" >/dev/null 2>&1 || { echo '{}'; exit 0; }
  # The saved description sits on an object in the response, or inside a JSON text block.
  # The first match in document order is the issue's own.
  saved="$(jq -r '
    .tool_response as $response
    | first(
        ($response | .. | objects | .description? | strings),
        ($response | .. | strings | (try fromjson catch empty) | .. | objects | .description? | strings)
      ) // empty
  ' <<<"$input" 2>/dev/null || true)"

  # A patch-only edit through the new tools has no body in its input and none in its response.
  if [ -z "$saved" ] && [ "$tool_name" != "mcp__linear__save_issue" ] \
    && jq -e '.tool_input | .description == null and .patch != null' <<<"$input" >/dev/null 2>&1; then
    saved="$(fetch_description "$(jq -r '.tool_input.id // empty' <<<"$input")" || true)"
  fi
  saved_length=${#saved}

  if [ -n "$saved" ] && [ "$saved_length" -gt "$ISSUE_CAP" ]; then
    jq -n --arg reason "The saved issue body is now ${saved_length} chars; the cap is ${ISSUE_CAP}, and a patch is bound by it too. The edit already landed: cut the body back to ${ISSUE_CAP} now with a save that sends the full description. Never route the overflow into a comment or a second issue." '{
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
  mcp__linear__save_issue | mcp__linear__CreateIssue | mcp__linear__UpdateIssue)
    description="$(jq -r '.tool_input.description // empty' <<<"$input")"
    description_length=${#description}

    if [ -n "$description" ] && [ "$description_length" -gt "$ISSUE_CAP" ]; then
      deny "Issue body is ${description_length} chars; the cap is ${ISSUE_CAP}. Cut the body to the ask and its criteria; genuine design depth goes in the linked doc or a Linear document, and build details drop. Never route the overflow into a comment or a second issue."
    fi
    allow
    ;;
  mcp__linear__save_comment)
    body="$(jq -r '.tool_input.body // empty' <<<"$input")"
    body_length=${#body}

    if [ -n "$body" ] && [ "$body_length" -gt "$COMMENT_CAP" ]; then
      deny "Comment body is ${body_length} chars; the cap is ${COMMENT_CAP}. Collapse to the clause that matters; push depth into the issue body, the linked doc, or the git log."
    fi
    allow
    ;;
  Bash)
    command="$(jq -r '.tool_input.command // empty' <<<"$input")"
    [ -n "$command" ] || allow

    # synthesis-body-cap: gated to bot-review.yml, the -f body=... value.
    if echo "$command" | grep -qF 'bot-review.yml'; then
      body_value="$(echo "$command" | grep -oP "(?<=-f body=[\"'])[^\"']*(?=[\"'])" | head -1 || true)"
      if [ -n "$body_value" ] && [ "${#body_value}" -gt "$SYNTH_CAP" ]; then
        deny "Synthesis verdict body is ${#body_value} chars; the cap is ${SYNTH_CAP}. Collapse to the resolved-findings clause and the verdict; the inline threads carry the detail."
      fi
    fi

    # reviewer-inline-comment-cap: the worst "body":"..." value is what counts.
    # It applies to a POST to pulls/.../{reviews,comments}.
    if echo "$command" | grep -qP 'pulls/[^ ]*/(reviews|comments)' && echo "$command" | grep -qE -- '(-X )?POST'; then
      worst=0
      while IFS= read -r bodyval; do
        inline_body_length=${#bodyval}
        [ "$inline_body_length" -gt "$worst" ] && worst=$inline_body_length
      done < <(echo "$command" | grep -oP '"body"\s*:\s*"(?:[^"\\]|\\.)*"' | sed -E 's/^"body"\s*:\s*"(.*)"$/\1/')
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
