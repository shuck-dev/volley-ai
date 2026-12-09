#!/usr/bin/env bash
# PostToolUse hook (matcher Read|Skill): appends one line to usage/usage.jsonl
# when a memory node is read or a skill is loaded. Never blocks, never prints, never runs git.

exec 2>/dev/null

. "$(dirname "${BASH_SOURCE[0]}")/usage-lib.sh" || exit 0

fields="$(jq -r '[.tool_name // "", .tool_input.file_path // "",
  (.tool_input.skill // .tool_input.name // ""), .session_id // "",
  .agent_id // "", .agent_type // ""] | join("\u001f")' 2>/dev/null)" || exit 0

IFS=$'\x1f' read -r tool path skill session agent_id agent_type <<<"$fields"

subagent=false
[ -n "$agent_id" ] && subagent=true

case "$tool" in
  Read)
    case "$path" in
      *.md) ;;
      *) exit 0 ;;
    esac
    case "$path" in
      */usage/*|*/.git/*|*/scratchpads/*) exit 0 ;;
    esac
    node="$(usage_node_name "$path")" || exit 0
    usage_append read "$node" "$session" "$subagent" "$agent_type" "$agent_id" "$(usage_rel_path "$path")"
    ;;
  Skill)
    [ -n "$skill" ] || exit 0
    usage_append skill "$skill" "$session" "$subagent" "$agent_type" "$agent_id"
    ;;
esac
exit 0
