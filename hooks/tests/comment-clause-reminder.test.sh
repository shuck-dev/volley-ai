#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/comment-clause-reminder.py"
passed=0
failed=0

# Prints the reminder text, or nothing when the hook stays quiet.
run() {
  python3 -B "$hook" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null
}

edit_payload() {
  local path="$1" old="$2" new="$3"

  jq -n --arg path "$path" --arg old "$old" --arg new "$new" \
    '{tool_name: "Edit", tool_input: {file_path: $path, old_string: $old, new_string: $new}}'
}

write_payload() {
  local content="$1" original="$2"

  jq -n --arg content "$content" --arg original "$original" \
    '{tool_name: "Write", tool_input: {file_path: "/x/ball.gd", content: $content}, tool_response: {originalFile: $original}}'
}

added() {
  edit_payload /x/ball.gd "" "$1" | run
}

expect() {
  local label="$1" pattern="$2" got="$3"

  if { [ -z "$pattern" ] && [ -z "$got" ]; } || { [ -n "$pattern" ] && [[ "$got" == *"$pattern"* ]]; }; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted [$pattern], got [$got]"
  fi
}

flags() {
  expect "reminder quotes $1" "$2" "$(added "$2")"
}

quiet() {
  expect "reminder stays quiet when $1" "" "$(added "$2")"
}

wordy="## Settles the purchase and empties the slot, keeping its place in the row."

echo "--- clauses"
flags "doc comment with trailing clause" "$wordy"
flags "why comment with trailing clause" "# The body sleeps in mid-air, so wake it."
expect "reminder quotes indented comment" "# The body sleeps" "$(added $'\t# The body sleeps in mid-air, so wake it.')"
flags "clause after introduction" "## When the ball lands, the dog runs, which takes a while."
flags "clause after list" "## Holds balls, bats and nets, so the dog can tidy them."
flags "clause after list opening sentence" "## The rim, ticks and caption, drawn under the needle."
flags "clause before issue reference" "# Bodies stay asleep in mid-air, so wake them, godot#64890."

echo "--- wanted clauses"
quiet "clause says what null means" "## The link among the children, or null when the item needs nothing."
quiet "clause says what -1 means" "## Index into the mesh, -1 for the unused placeholder."
quiet "clause says what 0 means" "## Bitmask of the layers the body is on, 0 for none."
quiet "clause gives unit" "## Shortest rest between two plays, in seconds."
quiet "clause gives unit with adjective" "## Lowest point the paddle can reach, in world pixels."
quiet "clause gives range" "## How hard an impact sounds, from 0 to 1."
quiet "clause gives limit" "## The next reading, climbing at most one notch."
quiet "clause gives return value" "## Loads the ball, returning whether the feeder kept it."
quiet "clause says when value is empty" "## The last state, empty before the first update."
quiet "clause gives other return value" "## Returns the setting, or [param default] when the key is unset."

echo "--- commas that start no clause"
quiet "comma is in plain list" "## Input, audio and the frame rate."
quiet "comma is in list with serial comma" "## The rim, ticks, numerals, and caption."
quiet "comma follows introduction" "## With autoplay on, Sam returns the ball."
quiet "comma is in code span" "## Calls \`setup(ball, so_it_goes)\` once."
quiet "comma is in BBCode" "## Calls [code]setup(ball, so it goes)[/code] once."
quiet "comma is in string" '## Shows "Ready, set, then go" on screen.'
quiet "comma is in number" "## Holds 1,445 lines."
quiet "comma is in parentheses" "## The point (x, as drawn) on screen."
quiet "clause is only BBCode reference" "## The frame to stop at, [param frame_count]."
quiet "comment has no comma" "## The dog."
quiet "line is gdlint directive" "# gdlint: disable=max-returns, so it fits"
quiet "line is todo" "# TODO: wake the body, so it falls."
quiet "clause is only issue reference" "# Bodies stay asleep in mid-air, godot#64890."
quiet "line is code with trailing comment" "var ball = 1  # held, so it stays"
quiet "line is code" "call(ball, so_it_goes)"

echo "--- file types"
expect "reminder quotes JavaScript comment" "// Wakes" "$(edit_payload /x/a.js "" "// Wakes the body, so it falls." | run)"
expect "reminder quotes shader comment" "// Wakes" "$(edit_payload /x/a.gdshader "" "// Wakes the body, so it falls." | run)"
expect "reminder quotes Python comment" "# Wakes" "$(edit_payload /x/a.py "" "# Wakes the body, so it falls." | run)"
expect "reminder stays quiet when line is shebang" "" "$(edit_payload /x/a.sh "" "#!/usr/bin/env bash, so there" | run)"
expect "reminder stays quiet when file is Markdown" "" "$(edit_payload /x/a.md "" "$wordy" | run)"
expect "reminder stays quiet when JavaScript line starts with hash" "" "$(edit_payload /x/a.js "" "$wordy" | run)"

echo "--- added lines only"
expect "reminder stays quiet when Edit keeps old comment" "" "$(edit_payload /x/ball.gd "$wordy" "$wordy"$'\nvar ball' | run)"
expect "reminder stays quiet when Edit only reindents comment" "" "$(edit_payload /x/ball.gd "$wordy" $'\t'"$wordy" | run)"
expect "reminder stays quiet when Write keeps old comment" "" "$(write_payload "$wordy"$'\nvar ball' "$wordy" | run)"
expect "reminder quotes comment Write adds" "$wordy" "$(write_payload "$wordy" "var ball" | run)"
expect "reminder quotes comment in new file" "$wordy" "$(write_payload "$wordy" "" | run)"

echo "--- output"
four=$'# One, so a.\n# Two, so b.\n# Three, so c.\n# Four, so d.'
expect "reminder quotes third line" "# Three" "$(added "$four")"
expect "reminder omits fourth line" "" "$(added "$four" | grep Four)"
expect "reminder asks what clause gives" "If not, stop at the comma." "$(added "$wordy")"
expect "reminder reports PostToolUse event" "PostToolUse" "$(edit_payload /x/a.gd "" "$wordy" | python3 -B "$hook" | jq -r '.hookSpecificOutput.hookEventName')"
expect "reminder never blocks" "" "$(edit_payload /x/a.gd "" "$wordy" | python3 -B "$hook" | jq -r '.decision // .hookSpecificOutput.permissionDecision // empty')"

echo "--- fails open"

for input in 'not json' '{}' '{"tool_name": "Edit", "tool_input": {"file_path": "a.gd"}}'; do
  output="$(python3 -B "$hook" <<<"$input" 2>&1)"
  expect "reminder exits 0 silently when input is $input" "0:" "$?:$output"
done

echo
echo "passed: $passed, failed: $failed"
[ "$failed" -eq 0 ]
