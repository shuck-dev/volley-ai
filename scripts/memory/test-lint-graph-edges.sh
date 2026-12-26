#!/usr/bin/env bash
# Tests for lint-graph-edges.sh.
# Creates temporary fixture forests and asserts exit codes + output.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LINT="$SCRIPT_DIR/lint-graph-edges.sh"

pass=0
fail=0

assert_exit() {
    local description="$1"
    local expected_exit="$2"
    shift 2
    local actual_exit=0
    "$@" >/dev/null 2>&1 || actual_exit=$?

    if [[ "$actual_exit" -eq "$expected_exit" ]]; then
        echo "PASS: $description"
        pass=$((pass + 1))
    else
        echo "FAIL: $description (expected exit $expected_exit, got $actual_exit)"
        fail=$((fail + 1))
    fi
}

assert_output_contains() {
    local description="$1"
    local expected_substring="$2"
    shift 2
    local output
    output=$("$@" 2>&1 || true)

    if grep -qF -- "$expected_substring" <<<"$output"; then
        echo "PASS: $description"
        pass=$((pass + 1))
    else
        echo "FAIL: $description (expected substring '$expected_substring' not found in output)"
        echo "  actual output: $output"
        fail=$((fail + 1))
    fi
}

# --- fixture helpers ---

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# Writes <dir>/<path>.md with an optional parent, which a third argument of "metadata" nests.
make_node() {
    local dir="$1"
    local path="$2"
    local parent="${3:-}"
    local nesting="${4:-}"
    local file="$dir/${path}.md"
    mkdir -p "$(dirname "$file")"

    if [[ -z "$parent" ]]; then
        printf -- '---\nname: %s\n---\nBody.\n' "$(basename "$path")" > "$file"
    elif [[ "$nesting" == "metadata" ]]; then
        printf -- '---\nname: %s\nmetadata:\n  parent: %s\n---\nBody.\n' "$(basename "$path")" "$parent" > "$file"
    else
        printf -- '---\nname: %s\nparent: %s\n---\nBody.\n' "$(basename "$path")" "$parent" > "$file"
    fi
}

# A forest needs its spine: MEMORY.md and trunk_unordered.md.
make_forest() {
    local dir="$WORK/$1"
    mkdir -p "$dir"
    make_node "$dir" "MEMORY"
    make_node "$dir" "trunk_unordered"
    printf '%s' "$dir"
}

# --- test 1: all parents resolve ---

DIR1=$(make_forest all-resolve)
make_node "$DIR1" "trunk_alpha"
make_node "$DIR1" "trunk_alpha/feedback_child_rule" "trunk_alpha"
make_node "$DIR1" "trunk_alpha/feedback_child_rule/project_grandchild" "feedback_child_rule"

assert_exit "lint exits 0 when all parents resolve" 0 "$LINT" "$DIR1"
assert_output_contains "lint reports 0 dangling and 0 untyped nodes when all parents resolve" \
    "0 dangling, 0 root/untyped nodes" "$LINT" "$DIR1"

# --- test 2: dangling parent exits non-zero ---

DIR2=$(make_forest dangling)
make_node "$DIR2" "feedback_orphaned_child" "feedback_nonexistent_parent"

assert_exit "lint exits 1 when parent is dangling" 1 "$LINT" "$DIR2"
assert_output_contains "lint reports edge when parent is dangling" \
    "dangling parent: feedback_orphaned_child -> feedback_nonexistent_parent" "$LINT" "$DIR2"

# --- test 3: a node with no parent is root/untyped, not a failure ---

DIR3=$(make_forest untyped)
make_node "$DIR3" "feedback_standalone"
make_node "$DIR3" "reference_another_standalone"

assert_exit "lint exits 0 when node has no parent" 0 "$LINT" "$DIR3"
assert_output_contains "lint counts 2 untyped nodes when 2 nodes have no parent" "0 dangling, 2 root/untyped nodes" "$LINT" "$DIR3"

# --- test 4: dangling parent in a subdir exits non-zero ---

DIR4=$(make_forest subdir)
make_node "$DIR4" "letters/2026-06-07-slug" "letters_nonexistent_root"

assert_exit "lint exits 1 when dangling parent is in subdirectory" 1 "$LINT" "$DIR4"
assert_output_contains "lint reports slug when dangling parent is in subdirectory" "letters_nonexistent_root" "$LINT" "$DIR4"

# --- test 5: parent nested under metadata: resolves ---

DIR5=$(make_forest metadata)
make_node "$DIR5" "trunk_beta"
make_node "$DIR5" "trunk_beta/feedback_nested" "trunk_beta" metadata
make_node "$DIR5" "trunk_beta/feedback_nested_dangling" "feedback_missing" metadata

assert_output_contains "lint flags only dangling edge when parents sit under metadata" \
    "1 dangling, 0 root/untyped nodes" "$LINT" "$DIR5"

# --- test 6: files outside the naming convention and under scripts/ are skipped ---

DIR6=$(make_forest skipped)
make_node "$DIR6" "skills/reconcile/SKILL" "nonexistent_skill_parent"
make_node "$DIR6" "scripts/feedback_fixture" "feedback_nonexistent"

assert_exit "lint exits 0 when only non-node files have dangling parents" 0 "$LINT" "$DIR6"
assert_output_contains "lint counts no non-node files" "0 dangling, 0 root/untyped nodes" "$LINT" "$DIR6"

# --- test 7: a dir with no spine is the wrong dir ---

DIR7="$WORK/no-spine"
make_node "$DIR7" "feedback_lonely"

assert_exit "lint exits 2 when directory has no spine" 2 "$LINT" "$DIR7"
assert_output_contains "lint names missing spine when directory has no spine" "no MEMORY.md/trunk spine" "$LINT" "$DIR7"
assert_exit "lint exits 1 when directory is missing" 1 "$LINT" "$WORK/does-not-exist"

# --- test 8: --tree renders a trunk with its children ---

assert_output_contains "lint renders grandchild when given --tree" "project_grandchild" "$LINT" --tree "$DIR1"
assert_output_contains "lint counts ordered trees when given --tree" "--- 1 ordered trees ---" "$LINT" --tree "$DIR1"

# --- test 9: user_* nodes are memory nodes ---

DIR9=$(make_forest user-node)
make_node "$DIR9" "trunk_gamma"
make_node "$DIR9" "trunk_gamma/user_profile" "trunk_gamma"
make_node "$DIR9" "user_standalone"

assert_output_contains "lint counts user node as untyped when it has no parent" "0 dangling, 1 root/untyped nodes" "$LINT" "$DIR9"
assert_output_contains "lint renders user node under trunk when given --tree" "user_profile" "$LINT" --tree "$DIR9"

# --- summary ---

echo ""
echo "Results: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
