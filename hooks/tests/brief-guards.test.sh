#!/usr/bin/env bash
# Covers josh-quote-guard.py, followup-cap.py and memory-brief-shape.py, which plugins/ runs unchanged.
# The single-quoted programs are jq, whose variables the shell must leave alone.
# shellcheck disable=SC2016
set -uo pipefail

hooks="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
transcript="$work/transcript.jsonl"
passed=0
failed=0
trap 'rm -r "$work"' EXIT

row() { jq -nc "$@" >> "$transcript"; }

human() { row --arg at "$1" --arg text "$2" '{type: "user", timestamp: $at, origin: {kind: "human"}, message: {content: $text}}'; }

queued() {
  row --arg at "$1" --arg text "$2" \
    '{type: "attachment", timestamp: $at, attachment: {type: "queued_command", origin: {kind: "human"}, prompt: $text}}'
}

says() { row --arg at "$1" --arg text "$2" '{type: "assistant", timestamp: $at, message: {content: [{type: "text", text: $text}]}}'; }

notification() {
  row --arg at "$1" --arg text "$2" '{type: "user", timestamp: $at, origin: {kind: "task-notification"}, message: {content: $text}}'
}

tool_output() {
  row --arg at "$1" --arg text "$2" \
    '{type: "user", timestamp: $at, message: {content: [{type: "tool_result", tool_use_id: "x", content: $text}]}}'
}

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

# A short answer, then a question that gets no answer.
human 2031-04-07T09:02:11.100Z "go on then"
says 2031-04-07T09:05:47.000Z "Should the lantern list get two more rows?"
notification 2031-04-07T09:05:52.000Z "the shed is open"
tool_output 2031-04-07T09:05:58.000Z "tool saw the shed"
says 2031-04-07T09:06:21.000Z "On it. The query string is \`?lamp=2\`, and the sign reads \"who?\" today."

quote deny "claim with no quote" 'Josh approved ("go on then", 2031-04-07) three crates.' "with no quote"
quote deny "approved by Josh" "Three crates approved by Josh." "with no quote"
quote deny "with Josh's approval" "Land this with Josh's approval." "with no quote"
quote deny "case variant" "JOSH SAID to do it." "with no quote"
quote deny "has agreed" "Josh has already agreed to it." "with no quote"
quote deny "says" "Josh says yes." "with no quote"
quote deny "plain said" "Josh said the fence is tall." "with no quote"
quote allow "conditional says" "When Josh says paint it, paint it."
quote allow "negation" "Josh has not approved this."
quote allow "no claim" "Review the diff."
quote allow "words without a claim" "Ask Josh before saving."
quote deny "approval from before the question" 'Josh approved: Josh, 2031-04-07T09:02:11Z: "go on then"' "after your last question"
quote deny "said yes is approval" 'Josh said yes. Josh, 2031-04-07T09:02:11Z: "go on then"' "after your last question"
quote allow "said may quote an older message" 'Josh said so. Josh, 2031-04-07T09:02:11Z: "go on then"'
quote allow "older quote with no claim" 'Josh, 2031-04-07T09:02:11Z: "go on then"'
quote deny "a said quote must still be real" 'Josh said it. Josh, 2031-04-07T09:02:11Z: "tar the roof"' "no message from Josh"
quote allow "date-only history" 'Josh, 2031-03-02: "the kettle lives on the left shelf"'
quote allow "date-only backs said" 'Josh said it. Josh, 2031-03-02: "nobody ever typed this"'
quote deny "date-only cannot back approval" 'Josh approved it. Josh, 2031-03-02: "go on then"' "date-only quote cannot back"
expect allow "date-only needs no transcript" "" josh-quote-guard.py Agent "$(brief 'Josh, 2031-03-02: "x"')" '{"transcript_path": "/nonexistent"}'

quote deny "notification is not Josh" 'Josh, 2031-04-07T09:05:52Z: "the shed is open"' "no message from Josh"
quote deny "tool result is not Josh" 'Josh, 2031-04-07T09:05:58Z: "tool saw the shed"' "no message from Josh"

human 2031-04-07T09:07:03.500Z "paint the north fence before   the rain arrives"
queued 2031-04-07T09:08:40.000Z "and the lamp too"
human 2031-04-07T09:09:00.000Z "call it \"north_fence\" there
and leave it"

quote allow "exact quote" 'Josh approved: Josh, 2031-04-07T09:08:40Z: "and the lamp too"'
quote allow "minute precision" 'Josh, 2031-04-07T09:08Z: "and the lamp too"'
quote allow "space, no zone" 'Josh, 2031-04-07 09:08: "and the lamp too"'
quote allow "UTC suffix" 'Josh, 2031-04-07 09:08 UTC: "and the lamp too"'
quote allow "offset" 'Josh, 2031-04-07T10:08:40+01:00: "and the lamp too"'
quote allow "curly quotes" 'Josh, 2031-04-07T09:08Z: “and the lamp too”'
quote allow "whitespace differences" 'Josh, 2031-04-07T09:07Z: "paint the north fence before the rain arrives"'
quote allow "quotes and lines inside" 'Josh, 2031-04-07T09:09Z: "call it "north_fence" there and leave it" then go.'
quote deny "part of a message" 'Josh, 2031-04-07T09:08Z: "lamp too"' "no message from Josh"
quote deny "changed word" 'Josh, 2031-04-07T09:08Z: "and the rope too"' "no message from Josh"
quote deny "changed case" 'Josh, 2031-04-07T09:08Z: "And the lamp too"' "no message from Josh"
quote deny "wrong minute" 'Josh, 2031-04-07T09:10Z: "and the lamp too"' "Josh sent it at 2031-04-07T09:08:40Z"
quote deny "wrong second" 'Josh, 2031-04-07T09:08:11Z: "and the lamp too"' "was not sent at"
quote allow "one fresh quote carries the approval" 'Josh agreed.
Josh, 2031-04-07T09:02:11Z: "go on then"
Josh, 2031-04-07T09:08Z: "and the lamp too"'
quote allow "date-only history beside a fresh approval" 'Josh approved.
Josh, 2031-03-02: "the gate stays shut"
Josh, 2031-04-07T09:08Z: "and the lamp too"'
quote deny "one bad quote among good" 'Josh, 2031-04-07T09:08Z: "and the lamp too"
Josh, 2031-04-07T09:08Z: "tar the roof"' "tar the roof"

expect deny "SendMessage is checked" "with no quote" josh-quote-guard.py SendMessage '{"to": "a1", "message": "Josh agreed."}'
expect allow "a minion's own call" "" josh-quote-guard.py Agent "$(brief "Josh agreed.")" '{"agent_id": "a1"}'
expect allow "structured message" "" josh-quote-guard.py SendMessage '{"to": "a1", "message": {"type": "shutdown_request"}}'
expect allow "other tool" "" josh-quote-guard.py Bash '{"command": "echo Josh said"}'
expect allow "missing transcript" "" josh-quote-guard.py Agent "$(brief 'Josh, 2031-04-07T09:08Z: "x"')" '{"transcript_path": "/nonexistent"}'

says 2031-04-07T09:30:00.000Z "Done."
row '{type: "assistant", timestamp: "2031-04-07T09:31:00Z", message: {content: [{type: "tool_use", id: "q", name: "AskUserQuestion", input: {}}]}}'
quote deny "a picker question counts" 'Josh approved: Josh, 2031-04-07T09:08Z: "and the lamp too"' "after your last question"

answered() {
  row --arg at "$1" --arg id "$2" --arg text "$3" --argjson failed "${4:-false}" \
    '{type: "user", timestamp: $at, message: {content: [{type: "tool_result", tool_use_id: $id,
      content: "The user answered: \($text)", is_error: $failed}]},
      toolUseResult: {questions: [], answers: {"Which one?": $text, "And?": "Neither"}}}'
}

answered 2031-04-07T09:32:00.000Z q "Only the blue ones"
quote allow "a picked answer backs approval" 'Josh approved: Josh, 2031-04-07T09:32Z: "Only the blue ones"'
quote allow "each answer is quotable" 'Josh, 2031-04-07T09:32Z: "Neither"'
quote deny "the whole result line is not his answer" 'Josh, 2031-04-07T09:32Z: "The user answered: Only the blue ones"' "no message from Josh"
answered 2031-04-07T09:33:00.000Z x "from another tool"
quote deny "another tool's answers" 'Josh, 2031-04-07T09:33Z: "from another tool"' "no message from Josh"
answered 2031-04-07T09:34:00.000Z q "refused" true
quote deny "a refused question" 'Josh, 2031-04-07T09:34Z: "refused"' "no message from Josh"

# The rows Claude Code writes for a message typed mid-turn.
: > "$transcript"
says 2031-04-07T09:05:47.000Z "Should the lantern list get two more rows?"
row '{type: "queue-operation", operation: "enqueue", timestamp: "2031-04-07T09:11:02.417Z", content: "go on then"}'
row '{type: "attachment", timestamp: "2031-04-07T09:11:09.000Z", isSidechain: false, attachment: {type: "queued_command",
  prompt: "go on then", commandMode: "prompt", origin: {kind: "human"}, humanTurn: true, timestamp: "2031-04-07T09:11:02.417Z"}}'
row '{type: "queue-operation", operation: "remove", timestamp: "2031-04-07T09:11:09.000Z", content: "go on then"}'
quote allow "a queued answer, at the time he sent it" 'Josh approved: Josh, 2031-04-07T09:11:02Z: "go on then"'
quote deny "the absorbing row time is not his" 'Josh, 2031-04-07T09:11:09Z: "go on then"' "Josh sent it at 2031-04-07T09:11:02Z"
says 2031-04-07T09:11:05.000Z "And the second fence?"
quote deny "sent before a later question, though absorbed after it" 'Josh approved: Josh, 2031-04-07T09:11:02Z: "go on then"' "after your last question"
: > "$transcript"

if grep -qx '{}' <<<"$("$hooks/josh-quote-guard.py" <<<'not json')"; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: unparsable input"; fi

: > "$transcript"
launch k memory-keeper keeper
launch r code-quality

for number in 1 2 3 4 5; do send "s$number" ak; done
send refused ak true
send other ar

message() { jq -nc --arg to "$1" '{to: $to, message: "more"}'; }

expect allow "sixth follow-up, refused ones uncounted" "" followup-cap.py SendMessage "$(message ak)"
send s6 keeper
expect deny "seventh by id" "Send a fresh memory-keeper" followup-cap.py SendMessage "$(message ak)"
expect deny "seventh by name" "had 6 follow-ups" followup-cap.py SendMessage "$(message keeper)"
expect allow "the current call is not counted" "" followup-cap.py SendMessage "$(message ak)" '{"tool_use_id": "s6"}'

for number in 1 2 3 4 5 6 7; do send "t$number" ar; done
expect allow "another agent type" "" followup-cap.py SendMessage "$(message ar)"
expect allow "unknown target" "" followup-cap.py SendMessage "$(message nobody)"
expect allow "a minion's own call" "" followup-cap.py SendMessage "$(message ak)" '{"agent_id": "a1"}'

launch l memory-keeper ledger $'Keep the lantern tally.\nLedger: usage/zz-tally.md'
launch m memory-keeper mention "Do not touch the Ledger: page."

for number in 1 2 3 4 5 6 7 8; do send "u$number" al; send "v$number" am; done
expect allow "a ledger keeper is not capped" "" followup-cap.py SendMessage "$(message al)"
expect allow "a ledger keeper by name" "" followup-cap.py SendMessage "$(message ledger)"
expect deny "Ledger: in mid-line is not the marker" "Send a fresh memory-keeper" followup-cap.py SendMessage "$(message am)"
expect deny "a marker in a follow-up does not exempt" "had 8 follow-ups" followup-cap.py SendMessage '{"to": "am", "message": "Ledger: now"}'

keeper() { jq -nc --arg text "$1" '{subagent_type: "memory-keeper", prompt: $text}'; }

shape() {
  local want="$1" label="$2" text="$3" contains="${4:-}"
  expect "$want" "$label" "$contains" memory-brief-shape.py Agent "$(keeper "$text")"
}

good="Josh, 2031-04-07T09:08Z: \"and the lamp too\""

shape allow "quotes and mine" "Josh's words:
- $good
- Josh, 2031-04-07T09:09Z: \"two
lines\"
Mine:
Add the lamp rule."
shape allow "none" "Josh's words: none
Mine: add it"
shape allow "markdown headings, curly apostrophe" "## Josh’s words:
none.
**Mine:** add it"
shape allow "bold header, qualified mine" "**Josh's words:**
$good
Mine (approved proposal): add it"
shape allow "dated words from a node" "Josh's words:
- Josh, 2031-03-02: \"the kettle lives on the left shelf\"
Mine: add it"
shape deny "no Josh part" "Mine: add it" "no \`Josh's words:\` part"
shape deny "no Mine part" "Josh's words: none" "no \`Mine:\` part"
shape deny "empty Mine" "Josh's words: none
Mine:" "is empty"
shape deny "paraphrase" "Josh's words: he wants a fence
Mine: add it" "other than verbatim"
shape deny "commentary after a quote" "Josh's words:
$good (meaning the lamp)
Mine: add it" "other than verbatim"
shape deny "quote without timestamp" "Josh's words:
- \"and the lamp too\"
Mine: add it" "takes this shape"
shape deny "empty Josh part" "Josh's words:
Mine: add it" "other than verbatim"
expect allow "another agent needs no shape" "" memory-brief-shape.py Agent "$(brief "do it")"
expect allow "follow-ups need no shape" "" memory-brief-shape.py SendMessage '{"to": "a", "message": "do it"}'

echo "brief-guards: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
