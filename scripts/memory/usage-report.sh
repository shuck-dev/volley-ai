#!/usr/bin/env bash
# Reports memory-node and skill usage from usage/usage.jsonl over a window.
# Read counts inform strengthening, never pruning: a rule that goes unread is a prompt to ask why.
#
# It takes an optional --days N window and an optional --log FILE.

set -uo pipefail

days=28

while [ "$#" -gt 0 ]; do
  case "$1" in
    --days) days="${2:?--days needs a number}"; shift 2 ;;
    --log) export VOLLEY_USAGE_LOG="${2:?--log needs a path}"; shift 2 ;;
    *) echo "usage: usage-report.sh [--days N] [--log FILE]" >&2; exit 2 ;;
  esac
done

case "$days" in
  ''|*[!0-9]*) echo "usage-report: --days must be a whole number" >&2; exit 2 ;;
esac

# shellcheck source=usage-lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/usage-lib.sh"
bank="$USAGE_GOLDEN_BANK"
cutoff="$(date -u -d "-$days days" +%Y-%m-%dT%H:%M:%SZ)"

# The boot sequence reads MEMORY and the nodes linked from its reading list without a Read the hook could see.
# Golden MEMORY.md keeps the orientation and trunk links.
# The Claude working-copy MEMORY.md keeps the boot steps and resident reflex links, so both contribute.
boot_names() {
  local memory directory rel
  echo MEMORY

  for memory in "$bank/MEMORY.md" "$USAGE_WORKING_BANK/MEMORY.md"; do
    [ -f "$memory" ] || continue
    directory="$(dirname "$memory")"
    grep -oE '\]\([^)]*\.md[^)]*\)' "$memory" 2>/dev/null \
      | sed -E 's/^\]\(//; s/\)$//; s/#.*$//' \
      | while IFS= read -r rel; do
          case "$rel" in *://*) continue ;; esac
          printf '%s\n' "$(usage_node_name "$directory/$rel")"
        done
  done
}

# Forest nodes as "name<TAB>kind<TAB>boot<TAB>path": memory nodes and skills.
forest() {
  local boot file
  boot="$(boot_names)"
  {
    echo "$bank/MEMORY.md"
    grep -rl --include='*.md' '^[[:space:]]*node_type: memory' "$bank" 2>/dev/null | grep -v -e '/\.git/'
  } | while read -r file; do
    printf '%s\tmemory\t%s\n' "$(usage_node_name "$file")" "$(usage_rel_path "$file")"
  done | sort -u | while IFS=$'\t' read -r name kind path; do
    if grep -qxF -- "$name" <<<"$boot"; then
      printf '%s\t%s\t1\t%s\n' "$name" "$kind" "$path"
    else
      printf '%s\t%s\t0\t%s\n' "$name" "$kind" "$path"
    fi
  done

  for file in "$bank"/skills/*/SKILL.md; do
    [ -e "$file" ] && printf '%s\tskill\t0\t%s\n' "$(usage_node_name "$file")" "$(usage_rel_path "$file")"
  done
}

forest_tsv="$(forest)"

if [ ! -s "$USAGE_LOG" ]; then
  echo "usage-report: no log at $USAGE_LOG yet"

  exit 0
fi

echo "Usage since $cutoff ($days days), from $USAGE_LOG"
echo
{
  printf 'node\treads\tskill-loads\tsurfaced\tlast-read\tnote\n'
  jq -Rr --arg cutoff "$cutoff" --arg forest "$forest_tsv" '
    ($forest | split("\n") | map(select(length > 0) | split("\t")
      | {key: .[0], value: {kind: .[1], boot: (.[2] == "1")}}) | from_entries) as $nodes
    | [., inputs | fromjson? | select(.ts >= $cutoff)]
    | group_by(.node)
    | map({node: .[0].node,
           reads: (map(select(.kind == "read")) | length),
           skills: (map(select(.kind == "skill")) | length),
           surfaced: (map(select(.kind == "surfaced")) | length),
           last: ((map(select(.kind == "read" or .kind == "skill") | .ts) | max) // null)})
    | sort_by(-(.reads + .skills), -.surfaced, .node)
    | .[]
    | [.node, .reads, .skills, .surfaced, ((.last // "-")[0:10]),
       (if ($nodes[.node].boot // false) then "boot-injected"
        elif ($nodes[.node] == null) then "not in forest" else "" end)]
    | @tsv' "$USAGE_LOG" 2>/dev/null
} | column -t -s $'\t'

echo
echo "Never in the log over the window (boot-injected nodes excluded):"
logged="$(jq -Rr --arg cutoff "$cutoff" 'fromjson? | select(.ts >= $cutoff) | .node' "$USAGE_LOG" 2>/dev/null | sort -u)"
never=0

while IFS=$'\t' read -r name kind boot path; do
  [ -n "$name" ] || continue
  [ "$boot" = 1 ] && continue
  grep -qxF -- "$name" <<<"$logged" && continue

  if [ "$name" = "$path" ]; then
    printf '  %s (%s)\n' "$name" "$kind"
  else
    printf '  %s [%s] (%s)\n' "$name" "$path" "$kind"
  fi
  never=$((never + 1))
done <<<"$forest_tsv"
echo "  total: $never"

exit 0
