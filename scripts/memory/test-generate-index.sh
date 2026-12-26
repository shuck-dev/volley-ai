#!/usr/bin/env bash
# Tests for generate-index.sh and the topic-exempt path in memory-file-char-cap.sh.
# Creates temporary fixture directories and asserts exit codes + output.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GEN="$SCRIPT_DIR/generate-index.sh"
HOOK="$(dirname "$SCRIPT_DIR")/../.claude/hooks/memory-file-char-cap.sh"
HOOK="$(cd "$(dirname "$SCRIPT_DIR")" && cd .. && pwd)/.claude/hooks/memory-file-char-cap.sh"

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

    if grep -qF "$expected_substring" <<<"$output"; then
        echo "PASS: $description"
        pass=$((pass + 1))
    else
        echo "FAIL: $description (expected '$expected_substring' not found)"
        echo "  actual output: $output"
        fail=$((fail + 1))
    fi
}

assert_output_not_contains() {
    local description="$1"
    local absent_substring="$2"
    shift 2
    local output
    output=$("$@" 2>&1 || true)

    if grep -qF "$absent_substring" <<<"$output"; then
        echo "FAIL: $description (unexpected '$absent_substring' found)"
        echo "  actual output: $output"
        fail=$((fail + 1))
    else
        echo "PASS: $description"
        pass=$((pass + 1))
    fi
}

assert_stdout_contains() {
    local description="$1"
    local expected_substring="$2"
    shift 2
    local output
    output=$("$@" 2>/dev/null || true)

    if grep -qF "$expected_substring" <<<"$output"; then
        echo "PASS: $description"
        pass=$((pass + 1))
    else
        echo "FAIL: $description (expected '$expected_substring' not found in stdout)"
        echo "  actual stdout: $output"
        fail=$((fail + 1))
    fi
}

assert_stdout_not_contains() {
    local description="$1"
    local absent_substring="$2"
    shift 2
    local output
    output=$("$@" 2>/dev/null || true)

    if grep -qF "$absent_substring" <<<"$output"; then
        echo "FAIL: $description (unexpected '$absent_substring' found in stdout)"
        echo "  actual stdout: $output"
        fail=$((fail + 1))
    else
        echo "PASS: $description"
        pass=$((pass + 1))
    fi
}

make_node() {
    local dir="$1"
    local slug="$2"
    local parent="${3:-}"
    local description="${4:-}"
    local file="$dir/${slug}.md"
    mkdir -p "$(dirname "$file")"

    {
        printf -- '---\n'
        [[ -n "$parent" ]] && printf 'parent: %s\n' "$parent"
        [[ -n "$description" ]] && printf 'description: %s\n' "$description"
        printf -- '---\n'
        printf 'Body text for %s.\n' "$slug"
    } > "$file"
}

# --- test 1: topic with children emits description and child list ---

DIR1=$(mktemp -d)
trap 'rm -rf "$DIR1"' EXIT

make_node "$DIR1" "my-topic" "" "The topic description."
make_node "$DIR1" "child-alpha" "my-topic" "Alpha child gist."
make_node "$DIR1" "child-beta" "my-topic" "Beta child gist."

assert_stdout_contains "index prints description when node is topic" "The topic description." "$GEN" "my-topic" "$DIR1"
assert_stdout_contains "index lists child-alpha when node is topic" "child-alpha" "$GEN" "my-topic" "$DIR1"
assert_stdout_contains "index lists child-beta when node is topic" "child-beta" "$GEN" "my-topic" "$DIR1"
assert_stdout_contains "index prints child-alpha gist when node is topic" "Alpha child gist." "$GEN" "my-topic" "$DIR1"
assert_stdout_contains "index prints child-beta gist when node is topic" "Beta child gist." "$GEN" "my-topic" "$DIR1"
assert_stdout_contains "index prints children header when node is topic" "Children:" "$GEN" "my-topic" "$DIR1"

# --- test 2: leaf node exits 0 and produces no stdout ---

DIR2=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2"' EXIT

make_node "$DIR2" "leaf-node" "" "A standalone leaf."

assert_exit "index exits 0 when node is leaf" 0 "$GEN" "leaf-node" "$DIR2"

leaf_stdout=$("$GEN" "leaf-node" "$DIR2" 2>/dev/null || true)

if [[ -z "$leaf_stdout" ]]; then
    echo "PASS: index prints nothing when node is leaf"
    pass=$((pass + 1))
else
    echo "FAIL: index prints nothing when node is leaf, got: $leaf_stdout"
    fail=$((fail + 1))
fi

# --- test 3: missing slug exits non-zero ---

DIR3=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3"' EXIT

make_node "$DIR3" "exists" "" ""

assert_exit "index exits 1 when slug is missing" 1 "$GEN" "no-such-slug" "$DIR3"

# --- test 4: no arguments exits 1 with usage message ---

DIR4=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4"' EXIT

assert_exit "index exits 1 when it gets no argument" 1 "$GEN"
assert_output_contains "index prints usage when it gets no argument" "usage" "$GEN"

# --- test 5: only direct children listed, not grandchildren ---

DIR5=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR5"' EXIT

make_node "$DIR5" "root-topic" "" "Root topic."
make_node "$DIR5" "mid-child" "root-topic" "Mid-level child."
make_node "$DIR5" "grandchild" "mid-child" "Grandchild gist."

assert_stdout_contains "index lists direct child when node has grandchild" "mid-child" "$GEN" "root-topic" "$DIR5"
assert_stdout_not_contains "index omits grandchild when node has grandchild" "grandchild" "$GEN" "root-topic" "$DIR5"

# --- test 6: child gist falls back to first prose line when no description: ---

DIR6=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR5" "$DIR6"' EXIT

cat > "$DIR6/prose-parent.md" <<'EOF'
---
description: The parent.
---
Parent body.
EOF

cat > "$DIR6/prose-child.md" <<'EOF'
---
parent: prose-parent
---
First prose line of child.
EOF

assert_stdout_contains "index prints first prose line when child has no description" "First prose line of child." "$GEN" "prose-parent" "$DIR6"

# --- test 7: char-cap hook exempts topic nodes ---
# Skips when the hook is absent or does not support MEMDIR_OVERRIDE.

hook_has_override=0

if [[ -f "$HOOK" ]] && grep -qF "MEMDIR_OVERRIDE" "$HOOK" 2>/dev/null; then
    hook_has_override=1
fi

if [[ "$hook_has_override" -eq 0 ]]; then
    echo "SKIP: cap hook cases when hook has no MEMDIR_OVERRIDE"
else
    DIR7=$(mktemp -d)
    trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR5" "$DIR6" "$DIR7"' EXIT

    make_node "$DIR7" "big-topic" "" "A topic with many children."
    make_node "$DIR7" "child-one" "big-topic" "Child one."
    make_node "$DIR7" "child-two" "big-topic" "Child two."

    long_content=""

    for index in $(seq 1 50); do
        long_content+="This is a line of content to push past 2000 chars. Line $index of the content.\n"
    done
    BIG_CONTENT=$(printf '%b' "$long_content")

    payload_topic=$(python3 -c "
import json, sys
path = '${DIR7}/big-topic.md'
content = sys.stdin.read()
print(json.dumps({'tool_name': 'Write', 'tool_input': {'file_path': path, 'content': content}}))
" <<< "$BIG_CONTENT")

    hook_result_topic=$(printf '%s' "$payload_topic" | MEMDIR_OVERRIDE="$DIR7" bash "$HOOK" 2>/dev/null || true)

    if grep -qF "deny" <<<"$hook_result_topic"; then
        echo "FAIL: cap hook allows topic node when it is over cap"
        fail=$((fail + 1))
    else
        echo "PASS: cap hook allows topic node when it is over cap"
        pass=$((pass + 1))
    fi

    payload_leaf=$(python3 -c "
import json, sys
path = '${DIR7}/child-one.md'
content = sys.stdin.read()
print(json.dumps({'tool_name': 'Write', 'tool_input': {'file_path': path, 'content': content}}))
" <<< "$BIG_CONTENT")

    hook_result_leaf=$(printf '%s' "$payload_leaf" | MEMDIR_OVERRIDE="$DIR7" bash "$HOOK" 2>/dev/null || true)

    if grep -qF "deny" <<<"$hook_result_leaf"; then
        echo "PASS: cap hook denies leaf node when it is over cap"
        pass=$((pass + 1))
    else
        echo "FAIL: cap hook denies leaf node when it is over cap"
        fail=$((fail + 1))
    fi
fi

# --- summary ---

echo ""
echo "Results: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
