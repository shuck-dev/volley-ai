#!/usr/bin/env bash
# Blocks creating a NEW memory node unless scan.sh ran in the last 15 minutes.
# Edits to existing nodes pass: extending a node is what a scan should lead to.

set -uo pipefail

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)"
path="$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)"

allow() { echo '{}'; exit 0; }

[ "$tool_name" = "Write" ] || allow
[ -n "$path" ] || allow

case "$path" in
  *.md) ;;
  *) allow ;;
esac

case "$path" in
  /home/josh/gamedev/volley-ai/trunk_*|/home/josh/.claude/projects/-home-josh-gamedev-volley/memory/*) ;;
  *) allow ;;
esac

[ -e "$path" ] && allow

stamp="${XDG_RUNTIME_DIR:-/tmp}/volley-memory-scan.stamp"

if [ -n "$(find "$stamp" -mmin -15 2>/dev/null)" ]; then
  allow
fi

jq -n '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: "New memory node: volley-ai updates go to the memory-keeper minion, which loads the reconcile skill. If you are memory-keeper, scan first. Run /home/josh/gamedev/volley-ai/scripts/memory/scan.sh <keywords> (it greps bodies too), extend an existing node if one covers the rule, and only then create a new one."
  }
}'
