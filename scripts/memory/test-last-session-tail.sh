#!/usr/bin/env bash
# Tests for last-session-tail.sh.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TAIL="$SCRIPT_DIR/last-session-tail.sh"

fixture="$(mktemp)"
trap 'rm -f "$fixture"' EXIT

cat > "$fixture" <<'JSONL'
{"type":"user","timestamp":"2026-01-01T10:00:00.000Z","message":{"content":"typed first"}}
{"type":"assistant","timestamp":"2026-01-01T10:00:20.000Z","message":{"content":[{"type":"text","text":"reply after the queued one"}]}}
{"type":"attachment","timestamp":"2026-01-01T10:00:30.000Z","attachment":{"type":"queued_command","origin":{"kind":"human"},"timestamp":"2026-01-01T10:00:10.000Z","prompt":"sent mid-turn"}}
{"type":"attachment","timestamp":"2026-01-01T10:00:40.000Z","attachment":{"type":"queued_command","origin":{"kind":"human"},"timestamp":"2026-01-01T10:00:40.000Z","prompt":[{"type":"text","text":"sent as blocks"}]}}
{"type":"attachment","timestamp":"2026-01-01T10:00:45.000Z","attachment":{"type":"queued_command","origin":{"kind":"human"},"prompt":"stamped on the line only"}}
{"type":"attachment","timestamp":"2026-01-01T10:00:50.000Z","attachment":{"type":"queued_command","origin":{"kind":"task-notification"},"timestamp":"2026-01-01T10:00:50.000Z","prompt":"agent finished"}}
{"type":"attachment","timestamp":"2026-01-01T10:00:55.000Z","attachment":{"type":"hook_success","content":"hook noise"}}
{"type":"user","isMeta":true,"timestamp":"2026-01-01T10:00:56.000Z","message":{"content":"meta noise"}}
{"type":"user","timestamp":"2026-01-01T10:00:5
JSONL

expected='10:00:00 user: typed first
10:00:10 user (queued): sent mid-turn
10:00:20 assistant: reply after the queued one
10:00:40 user (queued): sent as blocks
10:00:45 user (queued): stamped on the line only'

if ! output="$("$TAIL" "$fixture")"; then
    echo "FAIL: script exits 0 when transcript has no agent endings"

    exit 1
fi

actual="$(echo "$output" | sed -n '/^== last turns$/,/^$/p' | sed '1d;$d')"

if [ "$actual" = "$expected" ]; then
    echo "PASS: script prints only human and assistant turns in time order when messages are queued"
else
    echo "FAIL: script prints only human and assistant turns in time order when messages are queued"
    diff <(echo "$expected") <(echo "$actual") || true

    exit 1
fi

# The half-written last line of the fixture is closed off before the ending is appended.
printf '\n%s\n' '{"type":"user","message":{"content":"<summary>agent done</summary>"}}' >> "$fixture"

output="$("$TAIL" "$fixture")"

if grep -qx '<summary>agent done</summary>' <<< "$output"; then
    echo "PASS: script prints agent ending"
else
    echo "FAIL: script prints agent ending"

    exit 1
fi
