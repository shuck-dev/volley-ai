#!/usr/bin/env bash
# Tests for generate-roots.sh.
# Creates temporary fixture directories and asserts exit codes + output.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GEN="$SCRIPT_DIR/generate-roots.sh"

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

# --- fixture helpers ---

make_trunk() {
    local dir="$1"
    local slug="$2"
    local gist="${3:-gist for $slug}"
    cat > "$dir/${slug}.md" <<EOF
---
node_type: trunk
slug: $slug
---
$gist
EOF
}

make_trunk_with_node_type() {
    local dir="$1"
    local slug="$2"
    local node_type="$3"
    local gist="${4:-gist for $slug}"
    cat > "$dir/${slug}.md" <<EOF
---
node_type: $node_type
slug: $slug
---
$gist
EOF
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

# --- test 1: crown lists only trunks, not plain parentless nodes ---

DIR1=$(mktemp -d)
trap 'rm -rf "$DIR1"' EXIT

make_trunk "$DIR1" "trunk_alpha" "alpha trunk gist"
make_trunk "$DIR1" "trunk_beta" "beta trunk gist"
make_node "$DIR1" "plain-root" "" "a plain parentless node"
make_node "$DIR1" "child-node" "trunk_alpha" "a typed child"

assert_output_contains "crown lists trunk_alpha when it is trunk" "trunk_alpha" "$GEN" "$DIR1"
assert_output_contains "crown lists trunk_beta when it is trunk" "trunk_beta" "$GEN" "$DIR1"
assert_output_not_contains "crown omits parentless node when it is not trunk" "plain-root" "$GEN" "$DIR1"

# --- test 2: exactly five trunks produce exactly five trunk header lines ---

DIR2=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2"' EXIT

make_trunk "$DIR2" "trunk_one" "one"
make_trunk "$DIR2" "trunk_two" "two"
make_trunk "$DIR2" "trunk_three" "three"
make_trunk "$DIR2" "trunk_four" "four"
make_trunk "$DIR2" "trunk_five" "five"
make_node "$DIR2" "non-trunk-a" "" "not a trunk"
make_node "$DIR2" "non-trunk-b" "trunk_one" "typed child"

crown_count=$("$GEN" "$DIR2" 2>/dev/null | grep -c "^trunk_" || true)

if [[ "$crown_count" -eq 5 ]]; then
    echo "PASS: crown prints 5 trunk headers when forest has 5 trunks"
    pass=$((pass + 1))
else
    echo "FAIL: crown prints 5 trunk headers when forest has 5 trunks, got $crown_count"
    fail=$((fail + 1))
fi

# --- test 3: cap guard fires, exits 2, emits truncation notice ---

DIR3=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3"' EXIT

for index in $(seq 1 5); do
    make_trunk "$DIR3" "trunk_$(printf '%02d' "$index")" "gist number $index is here and takes space in the output buffer"
done

assert_exit "crown exits 2 when output is over budget" 2 "$GEN" "$DIR3" --budget 50

cap_output=$("$GEN" "$DIR3" --budget 50 2>&1 || true)

if grep -qF "truncated" <<<"$cap_output"; then
    echo "PASS: crown prints truncation notice when over budget"
    pass=$((pass + 1))
else
    echo "FAIL: crown prints truncation notice when over budget"
    echo "  output: $cap_output"
    fail=$((fail + 1))
fi

# --- test 4: gist from first prose line of trunk ---

DIR4=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4"' EXIT

cat > "$DIR4/trunk_prose.md" <<'EOF'
---
node_type: trunk
slug: trunk_prose
---
The prose gist for this trunk.
EOF

output=$("$GEN" "$DIR4" 2>/dev/null)

if grep -qF "The prose gist for this trunk." <<<"$output"; then
    echo "PASS: crown prints first prose line when trunk has no description"
    pass=$((pass + 1))
else
    echo "FAIL: crown prints first prose line when trunk has no description"
    echo "  output: $output"
    fail=$((fail + 1))
fi

# --- test 4b: gist from description: frontmatter field, ignoring prose ---

DIR4B=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR4B"' EXIT

cat > "$DIR4B/trunk_desc.md" <<'EOF'
---
node_type: trunk
slug: trunk_desc
description: Description field gist.
---
Prose that must not appear in the crown.
EOF

output=$("$GEN" "$DIR4B" 2>/dev/null)

if grep -qF "Description field gist." <<<"$output"; then
    echo "PASS: crown prints description field when trunk has one"
    pass=$((pass + 1))
else
    echo "FAIL: crown prints description field when trunk has one"
    echo "  output: $output"
    fail=$((fail + 1))
fi

if grep -qF "Prose that must not appear in the crown." <<<"$output"; then
    echo "FAIL: crown omits prose when trunk has description field"
    echo "  output: $output"
    fail=$((fail + 1))
else
    echo "PASS: crown omits prose when trunk has description field"
    pass=$((pass + 1))
fi

# --- test 4c: gist from summary: frontmatter field when no description: ---

DIR4C=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR4B" "$DIR4C"' EXIT

cat > "$DIR4C/trunk_summ.md" <<'EOF'
---
node_type: trunk
slug: trunk_summ
summary: Summary field gist.
---
EOF

output=$("$GEN" "$DIR4C" 2>/dev/null)

if grep -qF "Summary field gist." <<<"$output"; then
    echo "PASS: crown prints summary field when trunk has no description"
    pass=$((pass + 1))
else
    echo "FAIL: crown prints summary field when trunk has no description"
    echo "  output: $output"
    fail=$((fail + 1))
fi

# --- test 4d: subdirectory trunk_ files are NOT crowned (maxdepth 1) ---

DIR4D=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR4B" "$DIR4C" "$DIR4D"' EXIT

make_trunk "$DIR4D" "trunk_top" "top-level trunk gist"
mkdir -p "$DIR4D/letters"
cat > "$DIR4D/letters/trunk_nested.md" <<'EOF'
---
node_type: trunk
slug: trunk_nested
---
This trunk is nested and must not appear in the crown.
EOF

assert_output_contains "crown lists trunk when it is at top level" "trunk_top" "$GEN" "$DIR4D"
assert_output_not_contains "crown omits trunk when it is in subdirectory" "trunk_nested" "$GEN" "$DIR4D"

# --- test 4e: non-integer --budget exits 1 with a clear message ---

DIR4E=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR4B" "$DIR4C" "$DIR4D" "$DIR4E"' EXIT

make_trunk "$DIR4E" "trunk_aa" "short"

assert_exit "crown exits 1 when --budget is not integer" 1 "$GEN" "$DIR4E" --budget abc

budget_error=$("$GEN" "$DIR4E" --budget xyz 2>&1 || true)

if grep -qF "must be a positive integer" <<<"$budget_error"; then
    echo "PASS: crown says budget must be positive integer when --budget is not integer"
    pass=$((pass + 1))
else
    echo "FAIL: crown says budget must be positive integer when --budget is not integer, got $budget_error"
    fail=$((fail + 1))
fi

# --- test 5: exits 0 when all trunks fit in budget ---

DIR5=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR4B" "$DIR4C" "$DIR4D" "$DIR4E" "$DIR5"' EXIT

make_trunk "$DIR5" "trunk_aa" "short"
make_trunk "$DIR5" "trunk_bb" "short"

assert_exit "crown exits 0 when output is under budget" 0 "$GEN" "$DIR5" --budget 10000

# --- test 6: trunk_ filename with node_type: memory is still treated as a trunk ---
# The harness rewrites node_type to "memory" on any edit, so detection cannot rely on it.

DIR6=$(mktemp -d)
trap 'rm -rf "$DIR1" "$DIR2" "$DIR3" "$DIR4" "$DIR4B" "$DIR4C" "$DIR4D" "$DIR4E" "$DIR5" "$DIR6"' EXIT

make_trunk_with_node_type "$DIR6" "trunk_normalizer" "memory" "normalizer-safe trunk gist"
make_node "$DIR6" "plain-node" "" "should not appear"

assert_output_contains "crown lists trunk file when node_type is memory" "trunk_normalizer" "$GEN" "$DIR6"
assert_output_not_contains "crown omits plain node when it sits beside memory trunk" "plain-node" "$GEN" "$DIR6"

# --- summary ---

echo ""
echo "Results: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
