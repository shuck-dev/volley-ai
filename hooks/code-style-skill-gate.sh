#!/usr/bin/env bash
# Keeps the code-style and code-comments skills fresh at the moment a .gd, .tscn, .gdshader or .gdshaderinc file is written.
# A Read of a skill's file stamps too: a subagent has no Skill tool.

set -uo pipefail

# shellcheck source=hooks/reminder-window.sh
source "$(dirname "${BASH_SOURCE[0]}")/reminder-window.sh"

skills_directory="/home/josh/gamedev/volley-ai/skills"

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)"
session="$(jq -r '.session_id // "session"' <<<"$input" 2>/dev/null)"
agent="$(jq -r '.agent_id // "main"' <<<"$input" 2>/dev/null)"
stamp_directory="${VOLLEY_CODE_STYLE_STAMP_DIRECTORY:-${XDG_RUNTIME_DIR:-/tmp}/volley-code-style-skill}"

allow() { echo '{}'; exit 0; }

stamp_of() {
  case "$1" in
    code-style) echo "$stamp_directory/$session.$agent.stamp" ;;
    *) echo "$stamp_directory/$session.$agent.$1.stamp" ;;
  esac
}

stamp_now() {
  mkdir -p "$stamp_directory" 2>/dev/null
  touch "$(stamp_of "$1")" 2>/dev/null
  allow
}

case "$tool_name" in
  Skill)
    skill="$(jq -r '.tool_input.skill // empty' <<<"$input" 2>/dev/null)"

    case "$skill" in
      code-style|code-comments) stamp_now "$skill" ;;
    esac
    allow
    ;;
  Read)
    path="$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)"

    case "$path" in
      */code-style/SKILL.md) stamp_now code-style ;;
      */code-comments/SKILL.md) stamp_now code-comments ;;
    esac
    allow
    ;;
  Edit|Write) ;;
  *) allow ;;
esac

path="$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)"

case "$path" in
  *.gd|*.gdshader|*.gdshaderinc) needed=(code-style code-comments) ;;
  # A scene holds no comments.
  *.tscn) needed=(code-style) ;;
  *) allow ;;
esac

missing=()

for skill in "${needed[@]}"; do
  if ! stamp_is_fresh "$(stamp_of "$skill")"; then
    missing+=("$skill")
  fi
done

if [ "${#missing[@]}" -eq 0 ]; then
  allow
fi

jq -n --arg minutes "$reminder_window_minutes" --arg directory "$skills_directory" --arg extension "${path##*.}" '
  $ARGS.positional as $missing
  | ($missing | map("\"" + . + "\"") | join(" and ")) as $names
  | ($missing | map($directory + "/" + . + "/SKILL.md") | join(" and ")) as $paths
  | (if ($missing | index("code-style")) then ", read the BEST_PRACTICES.md and CODE_STYLE.md that code-style points to" else "" end) as $documents
  | {
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Writing a ." + $extension + " file: first load " + $names + " (Skill tool, or Read " + $paths + " in a subagent)" + $documents + ", then retry. A copy read earlier in the session does not count; a skill must load within the last " + $minutes + " minutes.")
    }
  }' --args "${missing[@]}"
