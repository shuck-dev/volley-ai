#!/usr/bin/env bash
# Fails when a parent: slug in the corpus has no matching .md file, and --tree renders the forest.
# The parent: key may sit at the top level or under metadata:, at any indent.

set -euo pipefail

BOLD=$'\033[1m'
CYAN=$'\033[36m'
BRIGHT_RED=$'\033[91m'
RED=$'\033[31m'
MAGENTA=$'\033[35m'
BRIGHT_YELLOW=$'\033[93m'
YELLOW=$'\033[33m'
GREEN=$'\033[32m'
BRIGHT_GREEN=$'\033[92m'
NC=$'\033[0m'

DEPTH_COLOURS=(
    "$BRIGHT_GREEN"
    "$GREEN"
    "$YELLOW"
    "$BRIGHT_YELLOW"
    "$MAGENTA"
    "$RED"
    "$BRIGHT_RED"
)

colour_at_depth() {
    local colour_index=$(($1-1))
    local last=$((${#DEPTH_COLOURS[@]}-1))
    printf '%s' "${DEPTH_COLOURS[$(( colour_index < last ? colour_index : last ))]}"
}


mode="lint"

while [[ "${1:-}" == -* ]]; do
    case "$1" in
        --tree|-tree) mode="tree" ;;
        --all|-all)   mode="all" ;;
        *) break ;;
    esac
    shift
done

# Default to the memory root this script ships in, so the forest is relocatable.
_SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MEMORY_DIR="${1:-$(cd "$_SELF_DIR/../.." && pwd)}"

if [[ ! -d "$MEMORY_DIR" ]]; then
    echo "lint-graph-edges: memory dir not found: $MEMORY_DIR" >&2

    exit 1
fi

# Prints a file's parent: slug, or nothing for a root.
is_memory_node() {
    local name dir

    name="$(basename "$1" .md)"
    dir="$(dirname "$1")"

    # Spine files and letters are always memory nodes.
    [[ "$name" == "MEMORY" ]]         && return 0
    [[ "$name" == "letters" ]]        && return 0
    [[ "$name" == trunk_* ]]          && return 0
    [[ "$dir" == */letters ]]         && return 0
    # Memory nodes follow a naming convention.
    [[ "$name" == feedback_* ]]       && return 0
    [[ "$name" == project_* ]]        && return 0
    [[ "$name" == reference_* ]]      && return 0
    [[ "$name" == user_* ]]           && return 0

    return 1
}

read_parent() {
    awk '
        /^---[[:space:]]*$/ { fence++; next }
        fence == 1 && /^[[:space:]]*parent:[[:space:]]*/ {
            sub(/^[[:space:]]*parent:[[:space:]]*/, ""); print; exit
        }
        fence >= 2 { exit }
    ' "$1"
}

dangling=0
orphans=0
# Maps each slug to its parent slug, for the tree render.
declare -A PARENT_OF
declare -A IS_NODE

while IFS= read -r -d '' filepath; do
    is_memory_node "$filepath" || continue
    filename="$(basename "$filepath" .md)"
    IS_NODE["$filename"]=1
    parent_value="$(read_parent "$filepath")"

    if [[ -z "$parent_value" ]]; then
        # Trunk files and MEMORY.md are intentional roots, not orphans.
        if [[ "$filename" != trunk_* && "$filename" != "MEMORY" ]]; then
            orphans=$((orphans + 1))
        fi
        PARENT_OF["$filename"]=""
        continue
    fi

    PARENT_OF["$filename"]="$parent_value"
done < <(find "$MEMORY_DIR" -path "$MEMORY_DIR/scripts" -prune -o -name "*.md" -print0 | sort -z)

# No spine means MEMORY_DIR is the wrong tree, not an empty forest.
if [[ -z "${IS_NODE[MEMORY]:-}" || -z "${IS_NODE[trunk_unordered]:-}" ]]; then
    echo "lint-graph-edges: $MEMORY_DIR has no MEMORY.md/trunk spine; wrong dir?" >&2

    exit 2
fi

# A parent may sit in any subdir, so match known nodes rather than a fixed path.
# A second pass, so a parent seen later in the walk still counts.
for child in "${!PARENT_OF[@]}"; do
    parent="${PARENT_OF[$child]}"
    [[ -z "$parent" ]] && continue

    if [[ -z "${IS_NODE[$parent]:-}" ]]; then
        echo "dangling parent: $child -> $parent (no node: $parent)"
        dangling=$((dangling + 1))
    fi
done

if [[ "$mode" == "tree" || "$mode" == "all" ]]; then
    # Render each root and descend its children.
    # A node with an empty or unresolved parent is treated as a root.
    print_children() {
        local parent="$1" indent="$2" depth="$3" child colour

        for child in $(printf '%s\n' "${!PARENT_OF[@]}" | sort); do
            if [[ "${PARENT_OF[$child]}" == "$parent" ]]; then
                colour="$(colour_at_depth "$depth")"
                printf '%s- %b\n' "$indent" "${colour}${child}${NC}"
                print_children "$child" "  $indent" $((depth + 1))
            fi
        done
    }
    # Show the WHOLE navigable surface: a fresh instance must be able to reach all of it.
    has_children() { grep -qx "$1" < <(printf '%s\n' "${PARENT_OF[@]}"); }
    is_root() { local parent="${PARENT_OF[$1]:-}"; [[ -z "$parent" || -z "${IS_NODE[$parent]:-}" ]]; }
    typed_roots=0

    for node in $(printf '%s\n' "${!IS_NODE[@]}" | sort); do
        if is_root "$node" && has_children "$node"; then
            [[ $typed_roots -gt 0 ]] && echo
            printf '%b\n' "${BOLD}${CYAN}${node}${NC}"
            print_children "$node" "  " 1
            typed_roots=$((typed_roots + 1))
        fi
    done
    printf '%b\n' "${GREEN}--- ${typed_roots} ordered trees ---${NC}"
fi

echo "lint-graph-edges: $dangling dangling, $orphans root/untyped nodes"

if [[ "$dangling" -gt 0 ]]; then
    exit 1
fi
