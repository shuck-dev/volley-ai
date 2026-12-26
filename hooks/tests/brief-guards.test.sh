#!/usr/bin/env bash
# Covers josh-quote-guard.py and followup-cap.py, which plugins/ runs unchanged.
# Every fixture is invented.
# The single-quoted programs are jq, whose variables the shell must leave alone.
# shellcheck disable=SC2016
set -uo pipefail

hooks="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
export VOLLEY_TRANSCRIPTS_DIR="$work/history"
mkdir "$VOLLEY_TRANSCRIPTS_DIR"
transcript="$work/transcript.jsonl"
log="$transcript"
passed=0
failed=0
trap 'rm -r "$work"' EXIT

row() { jq -nc "$@" >> "$log"; }

human() { row --arg at "$1" --arg text "$2" '{type: "user", timestamp: $at, origin: {kind: "human"}, message: {content: $text}}'; }

queued() {
  row --arg at "$1" --arg text "$2" '{type: "attachment", timestamp: $at, isSidechain: false,
    attachment: {type: "queued_command", commandMode: "prompt", origin: {kind: "human"}, prompt: $text, timestamp: $at}}'
}

says() { row --arg at "$1" --arg text "$2" '{type: "assistant", timestamp: $at, message: {content: [{type: "text", text: $text}]}}'; }

from() {
  row --arg at "$1" --arg kind "$2" --arg text "$3" '{type: "user", timestamp: $at, origin: {kind: $kind}, message: {content: $text}}'
}

tool_output() {
  row --arg at "$1" --arg text "$2" \
    '{type: "user", timestamp: $at, message: {content: [{type: "tool_result", tool_use_id: "x", content: $text}]}}'
}

asked() {
  row --arg id "$1" '{type: "assistant", message: {content: [{type: "tool_use", id: $id, name: "AskUserQuestion", input: {}}]}}'
}

answered() {
  local failed_call="${4:-false}" note="${5:-}"
  row --arg at "$1" --arg id "$2" --argjson answer "$3" --argjson failed "$failed_call" --arg note "$note" \
    '{type: "user", timestamp: $at, message: {content: [{type: "tool_result", tool_use_id: $id,
      content: "The user answered", is_error: $failed}]},
      toolUseResult: {questions: [], answers: {"Which crates?": $answer},
        annotations: (if $note == "" then {} else {"Which crates?": {notes: $note}} end)}}'
}

decide() {
  local script="$1" tool="$2" input="$3" extra="${4-}"
  [ -n "$extra" ] || extra='{}'
  jq -nc --arg tool "$tool" --argjson input "$input" --arg path "$transcript" --argjson extra "$extra" \
    '{tool_name: $tool, tool_input: $input, transcript_path: $path, tool_use_id: "current"} + $extra' |
    "$hooks/$script"
}

expect() {
  local want="$1" label="$2" contains="$3" output got
  shift 3
  output="$(decide "$@")"

  if grep -q '"deny"' <<<"$output"; then got=deny; else got=allow; fi

  if [ "$got" = "$want" ] && grep -qF -- "$contains" <<<"$output"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL: $label (want $want '$contains', got $output)"
  fi
}

brief() { jq -nc --arg text "$1" '{subagent_type: "code-quality", prompt: $text}'; }

quote() {
  local want="$1" label="$2" text="$3" contains="${4:-}"
  expect "$want" "$label" "$contains" josh-quote-guard.py Agent "$(brief "$text")"
}

# An earlier session of the project, searched alongside the calling one.
log="$VOLLEY_TRANSCRIPTS_DIR/earlier.jsonl"
human 2001-03-02T08:00:00.000Z "the kettle lives on the left shelf"

log="$transcript"
human 2001-04-07T09:02:11.100Z "paint the north fence before   the rain
arrives, then stop"
says 2001-04-07T09:05:47.000Z "Should the lantern list get two more rows?"
queued 2001-04-07T09:08:40.000Z "and the lamp too"
human 2001-04-07T09:09:00.000Z "call it \"north_fence\" there and \`leave\` it"
from 2001-04-07T09:10:00.000Z task-notification "the shed is open"
from 2001-04-07T09:11:00.000Z peer "bring the ladder round"
tool_output 2001-04-07T09:12:00.000Z "tool saw the shed"
row '{type: "user", isSidechain: true, timestamp: "2001-04-07T09:13:00Z", origin: {kind: "human"}, message: {content: "a minion was told this"}}'
asked q
answered 2001-04-07T09:14:00.000Z q '"Only the blue ones"' false "stack them by the door"
asked many
answered 2001-04-07T09:15:00.000Z many '["Red crates", "Green crates"]'
answered 2001-04-07T09:16:00.000Z other '"from another tool"'
answered 2001-04-07T09:17:00.000Z q '"refused outright"' true
human 2001-04-07T23:40:00.000Z "close the hatch tonight"
human 2001-04-07T23:41:00.000Z "I can't reach the loft... not yet"
long_message="$(printf 'filler%s ' {1..80})then hang the green lantern by the well $(printf 'padding%s ' {1..80})"
human 2001-04-07T23:42:00.000Z "$long_message"
human 2001-04-07T23:43:00.000Z 'open the ".oak" drawer tonight'
human 2001-04-07T23:44:00.000Z 'set pump="slow" at dusk'
human 2001-04-07T23:45:00.000Z "raise it by 3.5 feet, then paint the - post"

quote allow "quote guard allows exact words" 'Josh, 2001-04-07: "and the lamp too"'
quote allow "quote guard allows quote when it names PR" 'Josh, 2001-04-07, on PR #12: "and the lamp too"'
quote allow "quote guard allows quote when context is bracketed" 'Josh, 2001-04-07 (in the dialog), on the fence: "Only the blue ones"'
quote allow "quote guard allows quote when context holds colon" 'Josh, 2001-04-07, reading fence.gd:12: "and the lamp too"'
quote allow "quote guard allows quote when time is given to second" 'Josh, 2001-04-07T09:08:40Z: "and the lamp too"'
quote allow "quote guard allows quote when time of day is wrong" 'Josh, 2001-04-07T15:00Z: "and the lamp too"'
quote allow "quote guard allows quote when time has space and UTC" 'Josh, 2001-04-07 09:08 UTC: "and the lamp too"'
quote allow "quote guard allows quote when time offset names UTC day" 'Josh, 2001-04-08T00:40+01:00: "close the hatch tonight"'
quote allow "quote guard allows quote when quote marks are curly" 'Josh, 2001-04-07: “and the lamp too”'
quote allow "quote guard allows quote when it is part of message" 'Josh, 2001-04-07: "before the rain arrives"'
quote allow "quote guard allows quote when whitespace differs" 'Josh, 2001-04-07: "north fence before the   rain arrives, then stop"'
quote allow "quote guard allows quote when words start on next line" 'Josh, 2001-04-07, on the fence:
"and the lamp too"'
quote allow "quote guard allows quote when it holds inner quotes" 'Josh, 2001-04-07: "call it "north_fence" there" and then go.'
quote allow "quote guard allows quote when it holds backticks" 'Josh, 2001-04-07: "there and `leave` it"'
quote allow "quote guard allows quote when commentary follows it" 'Josh, 2001-04-07: "and the lamp too" (meaning the "porch" one), so add it.'
quote allow "quote guard allows quote when message was queued mid turn" 'Josh, 2001-04-07: "and the lamp too"'
quote allow "quote guard allows quote when it is picked answer" 'Josh, 2001-04-07: "Only the blue ones"'
quote allow "quote guard allows quote when it is note on answer" 'Josh, 2001-04-07: "stack them by the door"'
quote allow "quote guard allows quote when it is one of several picks" 'Josh, 2001-04-07: "Green crates"'
quote allow "quote guard allows quote when it comes from earlier session" 'Josh, 2001-03-02: "the kettle lives on the left shelf"'

quote deny "quote guard denies quote when words are made up" 'Josh, 2001-04-07: "tar the whole roof"' 'No message from Josh on 2001-04-07 contains'
quote deny "quote guard denies quote when made up words have context" 'Josh, 2001-04-07, on PR #12: "tar the whole roof"' "tar the whole roof"
quote deny "quote guard denies quote when made up words sit around inner quotes" 'Josh, 2001-04-07: "call it "south_wall" there"' "south_wall"
quote deny "quote guard denies quote when day is wrong" 'Josh, 2001-04-07: "the kettle lives on the left shelf"' "on 2001-04-07"
quote deny "quote guard denies quote when day has no session" 'Josh, 2001-05-01: "and the lamp too"' "on 2001-05-01"
quote deny "quote guard denies quote when case changes" 'Josh, 2001-04-07: "And the lamp too"' "And the lamp too"
quote deny "quote guard denies quote when it takes in commentary" 'Josh, 2001-04-07: "and the lamp too, which means the porch"' "porch"
quote deny "quote guard denies quote when source is task notification" 'Josh, 2001-04-07: "the shed is open"' "shed is open"
quote deny "quote guard denies quote when source is peer message" 'Josh, 2001-04-07: "bring the ladder round"' "ladder"
quote deny "quote guard denies quote when source is tool result" 'Josh, 2001-04-07: "tool saw the shed"' "tool saw"
quote deny "quote guard denies quote when source is subagent transcript row" 'Josh, 2001-04-07: "a minion was told this"' "minion was told"
quote deny "quote guard denies quote when source is another tool answer" 'Josh, 2001-04-07: "from another tool"' "another tool"
quote deny "quote guard denies quote when source is refused question" 'Josh, 2001-04-07: "refused outright"' "refused"
quote deny "quote guard denies brief when one quote among good ones is bad" 'Josh, 2001-04-07: "and the lamp too"
Josh, 2001-04-07: "tar the whole roof"' "tar the whole roof"
quote deny "quote guard denies bad quote when it follows code block" '```
x = 1
```
Josh, 2001-04-07: "tar the whole roof"' "tar the whole roof"

quote allow "quote guard allows quote when inside inline code span" 'The form is `Josh, 2001-04-07: "their words"`.'
quote allow "quote guard allows quote when inside fenced block" 'Use this form:
```
Josh, 2001-04-07: "their words"
```'
quote allow "quote guard allows quote when it is older than any transcript" 'Josh, 1999-06-10: "words nobody can look up"'
quote allow "quote guard allows quote when it never closes" 'Josh, 2001-04-07: "tar the whole roof'
quote allow "quote guard allows claim when it has no quote" "Josh approved it and Josh said to go."
quote allow "quote guard allows review brief when it has no quote" "Review the diff on origin/main...HEAD and report each finding with its file and line."
quote allow "quote guard allows build brief when it has quoted column name" 'Add a "Ledger" column to the table, keep the tests green and report the hash.'
quote allow "quote guard allows brief when it names Josh in passing" "Ask before saving, since Josh decides on priority. Run \`git log -3\`."
quote allow "quote guard allows dated note when it is not quote" "The plan dated 2001-04-07: \"tar the whole roof\" is a heading in it."

expect deny "quote guard denies made up quote when tool is SendMessage" "tar the roof" josh-quote-guard.py SendMessage \
  '{"to": "a1", "message": "Josh, 2001-04-07: \"tar the roof\""}'
expect allow "quote guard allows call when subagent makes it" "" josh-quote-guard.py Agent "$(brief 'Josh, 2001-04-07: "tar the roof"')" '{"agent_id": "a1"}'
expect allow "quote guard allows message when it is structured" "" josh-quote-guard.py SendMessage '{"to": "a1", "message": {"type": "shutdown_request"}}'
expect allow "quote guard allows call when tool is Bash" "" josh-quote-guard.py Bash '{"command": "echo Josh said"}'
expect allow "quote guard allows quote when transcript path is gone" "" josh-quote-guard.py Agent \
  "$(brief 'Josh, 1999-04-07: "x"')" '{"transcript_path": "/nonexistent"}'

VOLLEY_TRANSCRIPTS_DIR="$work/nowhere" expect allow "quote guard allows quote when no transcripts exist" "" josh-quote-guard.py Agent \
  "$(brief 'Josh, 2001-04-07: "tar the roof"')" '{"transcript_path": "/nonexistent"}'

quote deny "quote guard denies quote when last word is cut" 'Josh, 2001-04-07: "and the lamp to"' "and the lamp to"
quote deny "quote guard denies quote when first word is cut" 'Josh, 2001-04-07: "int the north fence"' "int the north fence"
quote deny "quote guard denies quote when contraction is cut" 'Josh, 2001-04-07: "I can"' 'contains \"I can\"'
quote allow "quote guard allows quote when contraction is whole" 'Josh, 2001-04-07: "I can'"'"'t reach"'

quote deny "quote guard denies quote when underscore name is cut" 'Josh, 2001-04-07: "_fence"' "_fence"
quote deny "quote guard denies quote when number is cut at end" 'Josh, 2001-04-07: "raise it by 3"' "raise it by 3"
quote deny "quote guard denies quote when number is cut at start" 'Josh, 2001-04-07: "5 feet"' "5 feet"
quote allow "quote guard allows quote when number is whole" 'Josh, 2001-04-07: "raise it by 3.5 feet"'
quote allow "quote guard allows quote when it adds full stop" 'Josh, 2001-04-07: "paint the north fence."'
quote allow "quote guard allows quote when it adds comma" 'Josh, 2001-04-07: "close the hatch," so shut it.'
quote deny "quote guard denies quote when piece is punctuation" 'Josh, 2001-04-07: "paint the - ..."' "paint the"

quote allow "quote guard allows quote when pieces are in order" 'Josh, 2001-04-07: "paint the north ... the rain arrives"'
quote allow "quote guard allows quote when ellipsis is one character" 'Josh, 2001-04-07: "paint the north … the rain arrives"'
quote allow "quote guard allows quote when ellipsis leads and trails" 'Josh, 2001-04-07: "... before the rain ..."'
quote allow "quote guard allows quote when ellipsis is in message" 'Josh, 2001-04-07: "loft... not yet"'
quote deny "quote guard denies quote when piece has two words" 'Josh, 2001-04-07: "paint the ... arrives, then stop"' "paint the"
quote deny "quote guard denies quote when short piece stands alone" 'Josh, 2001-04-07: "... the lamp"' "the lamp"
quote deny "quote guard denies quote when pieces are out of order" 'Josh, 2001-04-07: "the rain arrives ... paint the north"' "the rain arrives"
quote deny "quote guard denies quote when pieces come from two messages" 'Josh, 2001-04-07: "paint the north ... and the lamp"' "paint the north"
quote deny "quote guard denies quote when it is only ellipsis" 'Josh, 2001-04-07: "..."' 'contains \"...\"'

quote deny "quote guard denies wrong quote with offer of closest message" 'Josh, 2001-04-07: "close the hatch today"' 'Josh, 2001-04-07: \"close the hatch tonight\"'
quote deny "quote guard denies quote with note that nothing was said when day is empty" 'Josh, 2001-05-01: "and the lamp too"' "He sent nothing that day."

suggestion() {
  decide josh-quote-guard.py Agent "$(brief "$1")" |
    jq -r '.hookSpecificOutput.permissionDecisionReason' | grep '^Josh,'
}

quote deny "quote guard denies unrelated quote with no offer of message" 'Josh, 2001-04-07: "tar the whole roof"' "Nothing he sent that day is close to it."
offered="$(suggestion 'Josh, 2001-04-07: "close the hatch today"')"
quote allow "quote guard allows offered suggestion when it is pasted back" "$offered"

if [ -n "$offered" ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: quote guard offers suggestion when quote is close"; fi

pasted="$(suggestion 'Josh, 2001-04-07: "then hang the green lamp"')"
quote allow "quote guard allows long suggestion when it is pasted back" "$pasted"

if [ "${#pasted}" -lt 340 ] && grep -qF "then hang the green lantern" <<<"$pasted"; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL: quote guard cuts long message to matching stretch, got $pasted"
fi

quote allow "quote guard allows quote when inner quote starts with dot" 'Josh, 2001-04-07: "open the ".oak" drawer tonight"'
quote deny "quote guard denies quote when made up tail follows dotted inner quote" 'Josh, 2001-04-07: "open the ".oak" drawer and sell the barge"' "sell the barge"
quote allow "quote guard allows quote when inner quote follows equals sign" 'Josh, 2001-04-07: "set pump="slow" at dusk"'
quote deny "quote guard denies quote when made up tail follows equals sign quote" 'Josh, 2001-04-07: "set pump="slow" and drain the pond"' "drain the pond"
quote allow "quote guard allows quote when closing quote precedes full stop" 'He wrote Josh, 2001-04-07: "and the lamp too ". Then stop.'

printf 'x\n' > "$VOLLEY_TRANSCRIPTS_DIR/locked.jsonl"
chmod 000 "$VOLLEY_TRANSCRIPTS_DIR/locked.jsonl"
quote allow "quote guard allows quote when transcript is unreadable" 'Josh, 2001-04-07: "tar the whole roof"'
chmod 600 "$VOLLEY_TRANSCRIPTS_DIR/locked.jsonl"

if grep -qx '{}' <<<"$("$hooks/josh-quote-guard.py" <<<'not json')"; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: quote guard returns empty object when input is unparsable"; fi

: > "$transcript"

launch() {
  row --arg id "$1" --arg type "$2" --arg name "${3:-}" --arg prompt "${4:-}" \
    '{type: "assistant", message: {content: [{type: "tool_use", id: $id, name: "Agent",
      input: {subagent_type: $type, name: $name, prompt: $prompt}}]}}'
  row --arg id "$1" \
    '{type: "user", message: {content: [{type: "tool_result", tool_use_id: $id, content: "agentId: a\($id)"}]}, toolUseResult: {agentId: "a\($id)"}}'
}

send() {
  row --arg id "$1" --arg to "$2" \
    '{type: "assistant", message: {content: [{type: "tool_use", id: $id, name: "SendMessage", input: {to: $to, message: "more"}}]}}'
  row --arg id "$1" --argjson failed "${3:-false}" \
    '{type: "user", message: {content: [{type: "tool_result", tool_use_id: $id, content: "sent", is_error: $failed}]}}'
}

launch k memory-keeper keeper
launch r code-quality

for number in 1 2 3 4 5; do send "s$number" ak; done
send refused ak true
send other ar

message() { jq -nc --arg to "$1" '{to: $to, message: "more"}'; }

expect allow "followup cap allows sixth follow-up when refused ones are uncounted" "" followup-cap.py SendMessage "$(message ak)"
send s6 keeper
expect deny "followup cap denies seventh follow-up when addressed by id" "Send a fresh memory-keeper" followup-cap.py SendMessage "$(message ak)"
expect deny "followup cap denies seventh follow-up when addressed by name" "had 6 follow-ups" followup-cap.py SendMessage "$(message keeper)"
expect allow "followup cap allows follow-up when current call is uncounted" "" followup-cap.py SendMessage "$(message ak)" '{"tool_use_id": "s6"}'

for number in 1 2 3 4 5 6 7; do send "t$number" ar; done
expect allow "followup cap allows follow-up when agent type is another one" "" followup-cap.py SendMessage "$(message ar)"
expect allow "followup cap allows follow-up when target is unknown" "" followup-cap.py SendMessage "$(message nobody)"
expect allow "followup cap allows follow-up when subagent makes call" "" followup-cap.py SendMessage "$(message ak)" '{"agent_id": "a1"}'

launch l memory-keeper ledger $'Keep the lantern tally.\nLedger: usage/zz-tally.md'
launch m memory-keeper mention "Do not touch the Ledger: page."

for number in 1 2 3 4 5 6 7 8; do send "u$number" al; send "v$number" am; done

expect allow "followup cap allows follow-up when keeper has ledger" "" followup-cap.py SendMessage "$(message al)"
expect allow "followup cap allows follow-up when ledger keeper is addressed by name" "" followup-cap.py SendMessage "$(message ledger)"
expect deny "followup cap denies follow-up when Ledger: is mid line" "Send a fresh memory-keeper" followup-cap.py SendMessage "$(message am)"
expect deny "followup cap denies follow-up when marker is only in follow-up" "had 8 follow-ups" followup-cap.py SendMessage '{"to": "am", "message": "Ledger: now"}'

echo "brief-guards: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
