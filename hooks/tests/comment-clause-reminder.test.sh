#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/comment-clause-reminder.py"
errors="$(mktemp)"
passed=0
failed=0

# Prints the reminder text and any traceback, so a crash never passes for silence.
run() {
  python3 -B "$hook" 2>"$errors" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null
  grep Traceback "$errors"
}

edit_payload() {
  local path="$1" old="$2" new="$3"

  jq -n --arg path "$path" --arg old "$old" --arg new "$new" \
    '{tool_name: "Edit", tool_input: {file_path: $path, old_string: $old, new_string: $new}}'
}

write_payload() {
  local content="$1" response="$2"

  jq -n --arg content "$content" --argjson response "$response" \
    '{tool_name: "Write", tool_input: {file_path: "/x/ball.gd", content: $content}, tool_response: $response}'
}

update_of() {
  jq -n --arg original "$1" '{type: "update", originalFile: $original}'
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

wordy="## Pure static functions over a node tree, with no scene state."

echo "--- padded clauses"
flags "clause opening with 'with'" "$wordy"
flags "clause opening with -ing word" "## Jitters the sprite for a moment, restarting any shake already under way."
flags "clause opening with 'seen'" "## The machine's panel, seen through the inset."
flags "clause opening with -ed word" "## Seconds of play, faded with age."
flags "clause opening with 'which'" "## A court machine, which serves balls."
flags "clause opening with 'such as'" "## The node shown with the readout, such as its frame."
flags "clause opening with 'rather than'" "# The walk reads segments, rather than the whole line."
flags "later clause" "## Holds balls, bats and nets, without sorting them."
flags "doc comment with reason" "## Takes the item, so a refusal leaves it on the cursor."
flags "why comment with -ing clause" "# The body sleeps, waiting for a push."

echo "--- reasons in plain comments"

for reason in so as since because; do
  quiet "plain comment opens reason with '$reason'" "# The body sleeps, $reason it rests."
  flags "doc comment reason with '$reason'" "## The body sleeps, $reason it rests."
done
quiet "plain comment gives reason for second drain" "# One purchase at a time, as a second drain would orphan the flight."
expect "reminder stays quiet when JavaScript comment gives reason" "" "$(edit_payload /x/a.js "" "// Wakes the body, so it falls." | run)"

echo "--- earned clauses"
quiet "clause says when owner is null" "## The owner, or [code]null[/code] when unset."
quiet "clause holds null in BBCode" "## The owner, with [code]null[/code] for none."
quiet "clause holds null in backticks" "## The owner, with \`null\` for none."
quiet "clause holds number in BBCode" "## The index, with [code]-1[/code] for a miss."
quiet "clause holds INF" "## Height below which a ball needs the low stance, INF for never."
quiet "clause holds None" "# The verdict, with None for a pass."
quiet "clause says when value is empty" "## The last state, empty before the first update."
quiet "clause gives unit" "## The rest between plays, with jitter in seconds."
quiet "clause gives number" "## Columns that hold numbers, counted from 0."
quiet "clause gives limit" "## The next reading, climbing at most one notch."
quiet "clause gives share" "## How small the dog draws, as a share of its size."

echo "--- other openers"
quiet "clause opens with plain word" "## By default, the ball rests."
quiet "comment is list" "## The rim, the ticks, the caption."

for noun in string spring swing bring; do
  quiet "clause opens with '$noun'" "## Balls, $noun and nets."
done
quiet "clause gives floor" "## The balance, stopping never below the floor."
quiet "clause returns value" "## Loads the ball, returning whether the feeder kept it."
quiet "clause says doing nothing" "## Forwards to the overlay, doing nothing when there is no scene."
quiet "clause opens with 'nothing'" "## Reads the sheet, nothing else."
quiet "clause opens with 'need'" "## The stance, need not change."
quiet "clause opens with word starting 'so'" "## The notes, some loud."

echo "--- commas that start no clause"
quiet "comma is in code span" "## Calls \`setup(ball, so_it_goes)\` once."
quiet "comma is in BBCode" "## Calls [code]setup(ball, with_it)[/code] once."
quiet "comma is in string" '## Shows "Ready, so go" on screen.'
quiet "comma is in parentheses" "## The point (x, as drawn) on screen."
quiet "line is gdlint directive" "# gdlint: disable=max-returns, which fits"
quiet "line is todo" "# TODO: wake the body, without a push."
quiet "line is code with trailing comment" "var ball = 1  # held, without a push"
quiet "line is code" "call(ball, with_it)"

echo "--- file types"
expect "reminder quotes JavaScript comment" "// Wakes" "$(edit_payload /x/a.js "" "// Wakes the body, without a push." | run)"
expect "reminder quotes shader comment" "// Wakes" "$(edit_payload /x/a.gdshader "" "// Wakes the body, without a push." | run)"
expect "reminder quotes shader include comment" "// Wakes" "$(edit_payload /x/a.gdshaderinc "" "// Wakes the body, without a push." | run)"
expect "reminder quotes Python comment" "# Wakes" "$(edit_payload /x/a.py "" "# Wakes the body, without a push." | run)"
expect "reminder quotes shell comment" "# Wakes" "$(edit_payload /x/a.sh "" "# Wakes the body, without a push." | run)"
expect "reminder stays quiet when line is shebang" "" "$(edit_payload /x/a.sh "" "#!/usr/bin/env bash, with flags" | run)"
expect "reminder stays quiet when file is Markdown" "" "$(edit_payload /x/a.md "" "$wordy" | run)"
expect "reminder stays quiet when JavaScript line starts with hash" "" "$(edit_payload /x/a.js "" "$wordy" | run)"

echo "--- added lines only"
expect "reminder stays quiet when Edit keeps old comment" "" "$(edit_payload /x/ball.gd "$wordy" "$wordy"$'\nvar ball' | run)"
expect "reminder stays quiet when Edit only reindents comment" "" "$(edit_payload /x/ball.gd "$wordy" $'\t'"$wordy" | run)"
expect "reminder stays quiet when Write keeps old comment" "" "$(write_payload "$wordy"$'\nvar ball' "$(update_of "$wordy")" | run)"
expect "reminder quotes comment Write adds" "$wordy" "$(write_payload "$wordy" "$(update_of "var ball")" | run)"
expect "reminder quotes comment added to empty file" "$wordy" "$(write_payload "$wordy" "$(update_of "")" | run)"
expect "reminder quotes new file comment when original is null" "$wordy" "$(write_payload "$wordy" '{"type": "create", "originalFile": null}' | run)"
expect "reminder quotes new file comment when original is missing" "$wordy" "$(write_payload "$wordy" '{"type": "create"}' | run)"
expect "reminder stays quiet when update has null original" "" "$(write_payload "$wordy" '{"type": "update", "originalFile": null}' | run)"
expect "reminder stays quiet when update has no original" "" "$(write_payload "$wordy" '{"type": "update"}' | run)"

echo "--- output"
four=$'# One, with a.\n# Two, with b.\n# Three, with c.\n# Four, with d.'
expect "reminder quotes third line" "# Three" "$(added "$four")"
expect "reminder omits fourth line" "" "$(added "$four" | grep Four)"
expect "reminder quotes repeated line once" "1" "$(added "$wordy"$'\n'"$wordy" | grep -cF "$wordy")"
expect "reminder quotes indented comment" "# The body" "$(added $'\t# The body sleeps, without a push.')"
expect "reminder asks what clause gives" "the reason itself" "$(added "$wordy")"
expect "reminder reports PostToolUse event" "PostToolUse" "$(edit_payload /x/a.gd "" "$wordy" | python3 -B "$hook" | jq -r '.hookSpecificOutput.hookEventName')"
expect "reminder never blocks" "" "$(edit_payload /x/a.gd "" "$wordy" | python3 -B "$hook" | jq -r '.decision // .hookSpecificOutput.permissionDecision // empty')"

echo "--- crashes"

for input in 'not json' '{}' '{"tool_name": "Edit", "tool_input": {"file_path": "a.gd"}}'; do
  output="$(python3 -B "$hook" <<<"$input" 2>"$errors")"
  expect "reminder exits 0 with no output when input is $input" "0:" "$?:$output"
  expect "reminder prints traceback when input is $input" "Traceback" "$(cat "$errors")"
done

rm "$errors"
echo
echo "passed: $passed, failed: $failed"
[ "$failed" -eq 0 ]
