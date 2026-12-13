#!/usr/bin/env bash
# PostToolUse hook for Read, Skill and Bash that appends one line to usage/usage.jsonl.
# It logs a memory node read through Read or cat/head/tail in Bash, and a skill load.
# Never blocks, never prints, never runs git.

exec 2>/dev/null

# shellcheck source=usage-lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/usage-lib.sh" || exit 0

input="$(cat)"
fields="$(jq -r '[.tool_name // "", .tool_input.file_path // "",
  (.tool_input.skill // .tool_input.name // ""), .session_id // "",
  .agent_id // "", .agent_type // "", .cwd // ""] | join("\u001f")' <<<"$input" 2>/dev/null)" || exit 0

IFS=$'\x1f' read -r tool path skill session agent_id agent_type working_directory <<<"$fields"

subagent=false
[ -n "$agent_id" ] && subagent=true

# Logs a read for each memory .md file that a cat/head/tail in a Bash command names.
# A leading `cd X` moves the base for later relative paths, because segments split on command separators and newlines.
# Globs, expansions and quoted spaces are skipped, not guessed at.
usage_bash_reads() {
  local command="$1" base="$2" seg tok target skip word
  local -a toks

  while IFS= read -r seg; do
    read -ra toks <<<"$seg"
    [ "${#toks[@]}" -gt 0 ] || continue
    word="${toks[0]}"

    if [ "$word" = cd ]; then
      target="${toks[1]:-}"
      target="${target#[\"\']}"; target="${target%[\"\']}"

      case "$target" in
        ""|-|*[\$\`*?\[\{~\"\'\\]*) base="" ;;
        /*) base="$target" ;;
        *) [ -n "$base" ] && base="$base/$target" || base="" ;;
      esac
      continue
    fi

    case "$word" in cat|head|tail) ;; *) continue ;; esac
    skip=0

    for tok in "${toks[@]:1}"; do
      if [ "$skip" = 1 ]; then skip=0; continue; fi

      case "$tok" in
        [0-9]*[\<\>]|[\<\>]*) case "$tok" in *[\<\>]) skip=1 ;; esac; continue ;;
      esac
      tok="${tok#[\"\']}"; tok="${tok%[\"\']}"

      case "$tok" in
        *.md) ;;
        *) continue ;;
      esac

      case "$tok" in
        *[\$\`*?\[\{~\"\'\\]*) continue ;;
        /*) target="$tok" ;;
        *) [ -n "$base" ] || continue; target="$base/$tok" ;;
      esac
      target="$(realpath -ms -- "$target" 2>/dev/null)" || continue
      [ -f "$target" ] || continue

      case "$target" in
        */usage/*|*/.git/*|*/scratchpads/*) continue ;;
      esac
      node="$(usage_node_name "$target")" || continue
      usage_append read "$node" "$session" "$subagent" "$agent_type" "$agent_id" "$(usage_rel_path "$target")"
    done
  done < <(sed -E 's/(&&|\|\||;|\|)/\n/g' <<<"$command")
}

case "$tool" in
  Bash)
    command="$(jq -r '.tool_input.command // ""' <<<"$input" 2>/dev/null)" || exit 0
    [ -n "$command" ] || exit 0
    usage_bash_reads "$command" "$working_directory"
    ;;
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
