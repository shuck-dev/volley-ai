#!/usr/bin/env bash
# Keeps the code-style skill fresh at the moment a .gd, .tscn, .gdshader or .gdshaderinc file is written.
# A Read of the skill's file stamps too: a subagent has no Skill tool.

set -uo pipefail

# shellcheck source=hooks/reminder-window.sh
source "$(dirname "${BASH_SOURCE[0]}")/reminder-window.sh"

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)"
session="$(jq -r '.session_id // "session"' <<<"$input" 2>/dev/null)"
agent="$(jq -r '.agent_id // "main"' <<<"$input" 2>/dev/null)"
stamp_directory="${VOLLEY_CODE_STYLE_STAMP_DIRECTORY:-${XDG_RUNTIME_DIR:-/tmp}/volley-code-style-skill}"
stamp="$stamp_directory/$session.$agent.stamp"

allow() { echo '{}'; exit 0; }

stamp_now() {
  mkdir -p "$stamp_directory" 2>/dev/null
  touch "$stamp" 2>/dev/null
  allow
}

case "$tool_name" in
  Skill)
    skill="$(jq -r '.tool_input.skill // empty' <<<"$input" 2>/dev/null)"
    [ "$skill" = "code-style" ] && stamp_now
    allow
    ;;
  Read)
    path="$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)"

    case "$path" in
      */code-style/SKILL.md) stamp_now ;;
    esac
    allow
    ;;
  Edit|Write) ;;
  *) allow ;;
esac

path="$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)"

case "$path" in
  *.gd|*.tscn|*.gdshader|*.gdshaderinc) ;;
  *) allow ;;
esac

if stamp_is_fresh "$stamp"; then
  allow
fi

jq -n --arg minutes "$reminder_window_minutes" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: ("Writing a .gd, .tscn, .gdshader or .gdshaderinc file: load the code-style skill first (Skill tool, skill \"code-style\", or Read /home/josh/gamedev/volley-ai/skills/code-style/SKILL.md in a subagent), read the BEST_PRACTICES.md and CODE_STYLE.md it points to, then retry. A copy read earlier in the session does not count; the skill must load within the last " + $minutes + " minutes.")
  }
}'
