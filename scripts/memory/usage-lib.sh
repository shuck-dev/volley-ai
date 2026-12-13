#!/usr/bin/env bash
# Shared by usage-hook.sh, scan.sh and usage-report.sh for the usage log location, node names and the one-line append.
# Sourced, never run. It must stay silent and never exit the caller.

USAGE_LOG="${VOLLEY_USAGE_LOG:-/home/josh/gamedev/volley-ai/usage/usage.jsonl}"
USAGE_GOLDEN_BANK="${VOLLEY_USAGE_GOLDEN:-/home/josh/gamedev/volley-ai}"
USAGE_WORKING_BANK="${VOLLEY_USAGE_WORKING:-/home/josh/.claude/projects/-home-josh-gamedev-volley/memory}"
NODE_NAME_WIDTH=200

# Prints the node name for a file inside either bank, which is the frontmatter name or else the bank-relative path.
# Returns 1 outside both banks.
usage_node_name() {
  local file="$1" bank rel name

  for bank in "$USAGE_GOLDEN_BANK" "$USAGE_WORKING_BANK"; do
    case "$file" in
      "$bank"/*) rel="${file#"$bank"/}"; break ;;
    esac
  done
  [ -n "${rel:-}" ] || return 1
  name="$(awk '
    NR == 1 && !/^---[[:space:]]*$/ { exit }
    /^---[[:space:]]*$/ { fence++; if (fence == 2) exit; next }
    fence == 1 && /^name:/ {
      sub(/^name:[[:space:]]*/, ""); sub(/[[:space:]]+$/, "")
      gsub(/^"|"$/, ""); print; exit
    }
  ' "$file" 2>/dev/null)"
  [ -n "$name" ] || name="${rel%.*}"
  printf '%s' "${name:0:NODE_NAME_WIDTH}"
}

# Prints a file's path relative to its bank, without extension.
usage_rel_path() {
  local file="$1" bank

  for bank in "$USAGE_GOLDEN_BANK" "$USAGE_WORKING_BANK"; do
    case "$file" in
      "$bank"/*) file="${file#"$bank"/}"; printf '%s' "${file%.*}"; return 0 ;;
    esac
  done

  return 1
}

# Takes KIND, NODE, SESSION, SUBAGENT, AGENT_TYPE, AGENT_ID and an optional PATH, the bank-relative path kept because a node name can be free text.
# SUBAGENT is true, false or empty when unknown.
# One printf makes one write, so concurrent appenders cannot interleave inside a line.
usage_append() {
  local line
  line="$(jq -nc \
    --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg kind "$1" --arg node "$2" --arg session "$3" \
    --arg subagent "$4" --arg agent_type "$5" --arg agent_id "$6" --arg path "${7:-}" \
    '{ts: $ts, kind: $kind, node: $node,
      session: (if $session == "" then null else $session end),
      subagent: (if $subagent == "" then null else ($subagent == "true") end)}
     + (if $path != "" then {path: $path} else {} end)
     + (if $agent_type != "" then {agent_type: $agent_type} else {} end)
     + (if $agent_id != "" then {agent_id: $agent_id} else {} end)' 2>/dev/null)" || return 0
  [ -n "$line" ] || return 0
  mkdir -p "$(dirname "$USAGE_LOG")" 2>/dev/null
  printf '%s\n' "$line" >>"$USAGE_LOG" 2>/dev/null

  return 0
}
