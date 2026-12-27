#!/usr/bin/env bash
# The caps in caps.py.
# An issue body is checked before and after the call, as a patch has no full body.
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/caps.py"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
passed=0
failed=0

# The fake curl answers the saved-description lookup with STUB_DESCRIPTION, and fails when STUB_FAIL is set.
cat > "$workdir/curl" <<'STUB'
#!/usr/bin/env bash
[ -z "${STUB_FAIL:-}" ] || exit 22
echo "$*" >> "$STUB_LOG"
[ -z "${STUB_NULL_ISSUE:-}" ] || { jq -n '{data: {issue: null}}'; exit 0; }
jq -n --arg description "$STUB_DESCRIPTION" '{data: {issue: {description: $description}}}'
STUB
chmod +x "$workdir/curl"
export STUB_LOG="$workdir/requests.log"
unset LINEAR_API_KEY STUB_FAIL

long="$(printf 'x%.0s' $(seq 1 630))"
short="short body"

# Prints the deny or block reason, or nothing when the hook passes the call.
run() {
  "$hook" | jq -r '.hookSpecificOutput.permissionDecisionReason // .reason // empty' 2>/dev/null
}

pre() {
  jq -n --argjson input "$1" --arg tool "${TOOL:-mcp__linear__save_issue}" '{hook_event_name: "PreToolUse", tool_name: $tool, tool_input: $input}'
}

post() {
  jq -n --argjson input "$1" --argjson response "$2" --arg tool "${TOOL:-mcp__linear__save_issue}" \
    '{hook_event_name: "PostToolUse", tool_name: $tool, tool_input: $input, tool_response: $response}'
}

expect() {
  local label="$1" pattern="$2" got="$3"

  if { [ -z "$pattern" ] && [ -z "$got" ]; } || { [ -n "$pattern" ] && [[ "$got" == *$pattern* ]]; }; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted [$pattern], got [$got]"
  fi
}

patch='{"id": "SH-1", "patch": "replace a line"}'
as_text() { jq -n --arg description "$1" '[{type: "text", text: ({id: "SH-1", description: $description, project: {description: "p"}} | tojson)}]'; }
as_object() { jq -n --arg description "$1" '{id: "SH-1", description: $description}'; }

expect "caps hook denies save when description is over cap" "the cap is 600" "$(pre "$(jq -n --arg description "$long" '{description: $description}')" | run)"
expect "caps hook passes save when description is short" "" "$(pre "$(jq -n --arg description "$short" '{description: $description}')" | run)"
expect "caps hook blocks patch when text response is over cap" "now 630 chars" "$(post "$patch" "$(as_text "$long")" | run)"
expect "caps hook blocks patch when object response is over cap" "now 630 chars" "$(post "$patch" "$(as_object "$long")" | run)"
expect "caps hook says to resend full description when patch is over cap" "full description" "$(post "$patch" "$(as_text "$long")" | run)"
expect "caps hook passes patch when body is under cap" "" "$(post "$patch" "$(as_text "$short")" | run)"
expect "caps hook passes save when only state changes" "" "$(post '{"id": "SH-1", "state": "Done"}' "$(as_text "$long")" | run)"
expect "caps hook passes save when response is unparsable" "" "$(post "$patch" '"saved"' | run)"
expect "caps hook passes result when tool is Bash" "" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_input: {}, tool_response: {}}' | run)"

# CreateIssue and UpdateIssue are capped like save_issue.
# A CreateIssue response is {"issue": {id, title, identifier}} with no description.
created='{"issue": {"id": "1f42337e-150b-41f6-a4f3-414498ddc976", "title": "A title", "identifier": "SH-1"}}'
created_text="$(jq -n --argjson created "$created" '[{type: "text", text: ($created | tojson)}]')"
long_input="$(jq -n --arg description "$long" '{team: {key: "SH"}, title: "t", description: $description}')"

for tool in mcp__linear__CreateIssue mcp__linear__UpdateIssue; do
  TOOL="$tool"
  expect "caps hook denies $tool when description is over cap" "the cap is 600" "$(pre "$long_input" | run)"
  expect "caps hook passes $tool when description is short" "" "$(pre "$(jq -n --arg description "$short" '{description: $description}')" | run)"
  expect "caps hook passes $tool when input has no description" "" "$(pre '{"id": "SH-1", "state": {"type": "started"}}' | run)"
  expect "caps hook passes $tool result when create response has no description" "" "$(post "$long_input" "$created" | run)"
  expect "caps hook passes $tool result when create response is text block" "" "$(post "$long_input" "$created_text" | run)"
  expect "caps hook passes $tool result when only state changes" "" "$(post '{"id": "SH-1", "state": {"type": "started"}}' "$created" | run)"
done

# An UpdateIssue patch carries no body and its response none, so the saved description is read back from Linear.
TOOL=mcp__linear__UpdateIssue
export PATH="$workdir:$PATH"
export STUB_DESCRIPTION="$long"
expect "caps hook passes UpdateIssue patch when API key is missing" "" "$(post "$patch" "$created" | run)"
LINEAR_API_KEY=test-key
export LINEAR_API_KEY
: > "$STUB_LOG"
expect "caps hook blocks UpdateIssue patch when read back body is over cap" "now 630 chars" "$(post "$patch" "$created" | run)"
expect "caps hook reads back issue by id when UpdateIssue patches" '"id": "SH-1"' "$(cat "$STUB_LOG")"
expect "caps hook passes UpdateIssue patch when read back body is under cap" "" "$(post "$patch" "$created" | STUB_DESCRIPTION="$short" run)"
expect "caps hook passes UpdateIssue patch when read back fails" "" "$(post "$patch" "$created" | STUB_FAIL=1 STUB_DESCRIPTION="$long" run)"
expect "caps hook reports failed read back on stderr when issue is null" "read-back of the saved issue body failed" "$(post "$patch" "$created" | STUB_NULL_ISSUE=1 STUB_DESCRIPTION="$long" "$hook" 2>&1 >/dev/null)"
expect "caps hook blocks patch from response body when UpdateIssue response carries it" "now 630 chars" "$(post "$patch" "$(as_object "$long")" | STUB_DESCRIPTION="$short" run)"
TOOL=mcp__linear__save_issue
: > "$STUB_LOG"
expect "caps hook passes save_issue patch when response is empty" "" "$(post "$patch" "$created" | STUB_DESCRIPTION="$long" run)"
expect "caps hook sends no request when save_issue patches" "" "$(cat "$STUB_LOG")"
unset LINEAR_API_KEY
# UpdateIssue sends `issue: {id}` and a description that is a string or a list of patch and replace operations.
TOOL=mcp__linear__UpdateIssue
operation_input() { jq -n --arg type "$1" --arg value "$2" '{issue: {id: "SH-1"}, description: [{type: $type, value: $value}]}'; }
expect "caps hook denies UpdateIssue when replace operation is over cap" "Issue body is 630 chars" "$(pre "$(operation_input replace "$long")" | run)"
expect "caps hook passes UpdateIssue when replace operation is under cap" "" "$(pre "$(operation_input replace "$short")" | run)"
expect "caps hook passes UpdateIssue before call when patch operation is over cap" "" "$(pre "$(operation_input patch "$long")" | run)"
expect "caps hook skips read back when UpdateIssue replaces description" "" "$(post "$(operation_input replace "$short")" "$created" | STUB_DESCRIPTION="$long" run)"
LINEAR_API_KEY=test-key
export LINEAR_API_KEY
: > "$STUB_LOG"
expect "caps hook blocks UpdateIssue patch operation when read back body is over cap" "now 630 chars" "$(post "$(operation_input patch "$short")" "$created" | STUB_DESCRIPTION="$long" run)"
expect "caps hook reads back issue.id when UpdateIssue input holds issue object" '"id": "SH-1"' "$(cat "$STUB_LOG")"
expect "caps hook passes UpdateIssue patch operation when read back body is under cap" "" "$(post "$(operation_input patch "$short")" "$created" | STUB_DESCRIPTION="$short" run)"
unset LINEAR_API_KEY
expect "caps hook reports skipped read back on stderr when API key is missing" "not read back" "$(post "$(operation_input patch "$short")" "$created" | "$hook" 2>&1 >/dev/null)"
# The connector renamed save_comment to PostComment and EditComment, which carry the text in `body`.
long_comment="$(printf 'c%.0s' $(seq 1 330))"

for tool in mcp__linear__save_comment mcp__linear__PostComment mcp__linear__EditComment; do
  TOOL="$tool"
  expect "caps hook denies $tool when comment is over cap" "Comment body is 330 chars" "$(pre "$(jq -n --arg body "$long_comment" '{body: $body}')" | run)"
  expect "caps hook passes $tool when comment is short" "" "$(pre "$(jq -n --arg body "$short" '{body: $body}')" | run)"
  expect "caps hook passes $tool when comment is at cap" "" "$(pre "$(jq -n --arg body "$(printf 'c%.0s' $(seq 1 300))" '{body: $body}')" | run)"
  expect "caps hook passes $tool when call has no body" "" "$(pre '{"comment": "C-1"}' | run)"
done
TOOL=mcp__linear__CreateComment
expect "caps hook passes unrelated Linear tool when description is over cap" "" "$(pre '{"description": "'"$long"'"}' | run)"

for tool in mcp__linear__createissue mcp__linear__updateissue mcp__linear__postcomment mcp__linear__editcomment mcp__linear__BulkUpdateIssue; do
  TOOL="$tool"
  expect "caps hook passes near miss tool $tool when text is over cap" "" "$(pre '{"description": "'"$long"'", "body": "'"$long_comment"'"}' | run)"
done
TOOL=mcp__linear__UpdateIssue
expect "caps hook finds linear-issue.py when run from another directory" "the cap is 600" "$(cd / && pre "$(jq -n --arg description "$long" '{description: $description}')" | run)"
TOOL=Bash
inline_command="gh api repos/o/r/pulls/1/reviews -X POST -d '{\"body\":\"$(printf 'b%.0s' $(seq 1 330))\"}'"
expect "caps hook denies inline review comment when it is over cap" "An inline review comment is 330 chars" "$(pre "$(jq -n --arg command "$inline_command" '{command: $command}')" | run)"

# The acceptance criteria limit, on a full description before the call and on the saved body after a patch.
TOOL=mcp__linear__UpdateIssue
export STUB_DESCRIPTION=""
items() { local index; for index in $(seq 1 "$2"); do printf '%s kite %s flies\n' "$1" "$index"; done; }
with_criteria() { printf '## Acceptance criteria\n\n%s\n' "$(items - "$1")"; }
full_input() { jq -n --arg description "$1" '{description: $description}'; }
way_out="Merge criteria that describe one behaviour first; if the work is really two pieces, give each its own issue and criteria."
over_message="Issue body has 5 acceptance criteria; the limit is 4. $way_out"
saved_over_message="saved issue body now has 5 acceptance criteria; the limit is 4."
filler="$(printf 'x%.0s' $(seq 1 600))"
both="$(printf '%s\n\n%s' "$(with_criteria 5)" "$filler")"

expect "caps hook passes save when criteria count is at limit" "" "$(pre "$(full_input "$(with_criteria 4)")" | run)"
expect "caps hook denies save when criteria count is over limit" "$over_message" "$(pre "$(full_input "$(with_criteria 5)")" | run)"
expect "caps hook denies replace operation when criteria count is over limit" "$over_message" "$(pre "$(operation_input replace "$(with_criteria 5)")" | run)"
expect "caps hook counts criteria when bold title is underlined" "$over_message" "$(pre "$(full_input "$(printf '<u>**Acceptance criteria**</u>\n\n%s\n' "$(items - 5)")")" | run)"
expect "caps hook counts criteria when title is plain line" "$over_message" "$(pre "$(full_input "$(printf 'Acceptance criteria:\n%s\n' "$(items - 5)")")" | run)"
expect "caps hook counts criteria when plain title is capitalised" "$over_message" "$(pre "$(full_input "$(printf 'Acceptance Criteria:\n%s\n' "$(items - 5)")")" | run)"
expect "caps hook counts criteria when plain labels group them" "$over_message" "$(pre "$(full_input "$(printf '%s\n\nDog:\n%s\n' "$(with_criteria 3)" "$(items - 2)")")" | run)"
expect "caps hook counts criteria when items are numbered" "$over_message" "$(pre "$(full_input "$(printf '## Acceptance criteria\n\n%s\n%s\n' "$(items 1. 3)" "$(items '2)' 2)")")" | run)"
expect "caps hook counts criteria when lines end in CRLF" "$over_message" "$(pre "$(full_input "$(with_criteria 5 | sed 's/$/\r/')")" | run)"
expect "caps hook counts criteria when item holds bold text" "$over_message" "$(pre "$(full_input "$(printf '## Acceptance criteria\n\n- [ ] **Knob** clicks\n%s\n' "$(items - 4)")")" | run)"
expect "caps hook passes save when long list is under later underlined title" "" "$(pre "$(full_input "$(printf '%s\n\n<u>**Notes**</u>\n\n%s\n' "$(with_criteria 2)" "$(items - 5)")")" | run)"
expect "caps hook counts star bullets when colon is inside bold title" "$over_message" "$(pre "$(full_input "$(printf '**Acceptance criteria:**\n\n%s\n' "$(items '*' 5)")")" | run)"
expect "caps hook counts checkboxes when colon follows bold title" "$over_message" "$(pre "$(full_input "$(printf '**Acceptance criteria**:\n%s\n%s\n' "$(items '- [ ]' 3)" "$(items '* [x]' 2)")")" | run)"
expect "caps hook passes save when extra items are nested" "" "$(pre "$(full_input "$(printf '%s\n%s\n' "$(with_criteria 4)" "$(items '  -' 3)")")" | run)"
expect "caps hook passes save when long list is under later heading" "" "$(pre "$(full_input "$(printf '%s\n\n## Notes\n\n%s\n' "$(with_criteria 2)" "$(items - 5)")")" | run)"
expect "caps hook passes save when long list is under later bold line" "" "$(pre "$(full_input "$(printf '%s\n\n**Notes**\n\n%s\n' "$(with_criteria 2)" "$(items - 5)")")" | run)"
expect "caps hook passes save when body has no criteria section" "" "$(pre "$(full_input "$(items - 5)")" | run)"
expect "caps hook passes save when only state changes on issue over criteria limit" "" "$(post '{"id": "SH-1", "state": "Done"}' "$(as_object "$(with_criteria 5)")" | run)"
expect "caps hook blocks patch when saved criteria count is over limit" "$saved_over_message" "$(post "$patch" "$(as_text "$(printf '## Acceptance criteria\n\n%s\n' "$(items '*' 5)")")" | run)"
expect "caps hook passes patch when saved criteria count is at limit" "" "$(post "$patch" "$(as_text "$(with_criteria 4)")" | run)"
reason="$(pre "$(full_input "$both")" | run)"
expect "caps hook names length when body breaks both limits" "the cap is 600" "$reason"
expect "caps hook names criteria when body breaks both limits" "$over_message" "$reason"
reason="$(post "$patch" "$(as_text "$both")" | run)"
expect "caps hook names length when patched body breaks both limits" "the cap is 600" "$reason"
expect "caps hook names criteria when patched body breaks both limits" "$saved_over_message" "$reason"

# The PR body cap on gh pr create and gh pr edit.
TOOL=Bash
text_of() { printf 'p%.0s' $(seq 1 "$1"); }
command_input() { jq -n --arg command "$1" --arg cwd "${2:-$workdir}" '{hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: {command: $command}, cwd: $cwd}'; }
pr_reason() { command_input "$@" | run; }
pr_stderr() { command_input "$@" | { "$hook" >/dev/null; } 2>&1; }
at_cap="$(text_of 800)"
over="$(text_of 801)"
printf '%s\n' "$at_cap" > "$workdir/at-cap.md"
printf '%s' "$over" > "$workdir/over.md"
printf '%s\n\nCloses #7.\n' "$(text_of 790)" > "$workdir/closes.md"
printf 'Fixed lint.\n\n---\n\n%s\n' "$over" > "$workdir/bump.md"
printf '%s\n---\nRelease notes.\n' "$over" > "$workdir/long-fixes.md"
pr_over="PR body is 801 chars; the cap is 800. Cut the notes first, then the bullets"
unchecked="a PR body could not be read, so it went unchecked"
# shellcheck disable=SC2016
heredoc="$(printf 'gh pr create --title t --body "$(cat <<%s\n%s\nEOF\n)"' "'EOF'" "$over")"
stdin_heredoc="$(printf 'gh pr create -F - <<EOF\n%s\nEOF' "$over")"
# shellcheck disable=SC2016
quoted_commit="$(printf 'git commit -m "$(cat <<%s\ndocs: how gh pr create --body %s reads\nEOF\n)"' "'EOF'" "$over")"

for flags in "create --body $over" "create -b $over" "create --body=$over" "create -b=$over" "create -db $over" \
  "edit 7 --body $over" "edit 7 --body-file $workdir/over.md" "create --body-file=$workdir/over.md" \
  "create -F $workdir/over.md" "create -F=$workdir/over.md" "new --body-file over.md"; do
  expect "caps hook denies gh pr ${flags//$over/long-text} when body is over cap" "$pr_over" "$(pr_reason "gh pr $flags")"
done
expect "caps hook passes PR body when it is at cap" "" "$(pr_reason "gh pr create --body $at_cap")"
expect "caps hook passes PR body file when it is at cap with final newline" "" "$(pr_reason "gh pr create -F $workdir/at-cap.md")"
expect "caps hook counts Closes line in PR body" "PR body is 802 chars" "$(pr_reason "gh pr create -F $workdir/closes.md")"
expect "caps hook passes PR body when only part below separator is long" "" "$(pr_reason "gh pr edit 7 -F $workdir/bump.md")"
expect "caps hook denies PR body when part above separator is over cap" "$pr_over" "$(pr_reason "gh pr edit 7 -F $workdir/long-fixes.md")"
expect "caps hook denies PR body from heredoc substitution when over cap" "$pr_over" "$(pr_reason "$heredoc")"
expect "caps hook denies PR body from heredoc on standard input when over cap" "$pr_over" "$(pr_reason "$stdin_heredoc")"
expect "caps hook denies PR body when gh names repository first" "$pr_over" "$(pr_reason "gh -R o/r pr create --body $over")"
expect "caps hook denies PR body when command runs inside bash string" "$pr_over" "$(pr_reason "bash -c 'gh pr create --body $over'")"
expect "caps hook passes gh pr edit when only title changes" "" "$(pr_reason "gh pr edit 7 --title $over")"
expect "caps hook passes gh pr edit when only label changes" "" "$(pr_reason "gh pr edit 7 --add-label $over")"
expect "caps hook passes gh pr edit when title value looks like body flag" "" "$(pr_reason "gh pr edit 7 --title --body=$over")"
expect "caps hook passes gh issue create when body is over cap" "" "$(pr_reason "gh issue create --body $over")"
expect "caps hook passes commit when message quotes gh pr create" "" "$(pr_reason "$quoted_commit")"
expect "caps hook passes echo when text quotes gh pr create" "" "$(pr_reason "echo 'gh pr create --body $over'")"

# shellcheck disable=SC2016
for flags in "-F $workdir/missing.md" '--body "$BODY"' '--body "$(cat notes.md)"' "-F -"; do
  expect "caps hook passes gh pr create $flags when body is unreadable" "" "$(pr_reason "gh pr create $flags")"
  expect "caps hook reports unchecked body on stderr for gh pr create $flags" "$unchecked" "$(pr_stderr "gh pr create $flags")"
done
expect "caps hook reports unchecked body when relative file follows cd" "$unchecked" "$(pr_stderr "cd sub && gh pr create -F over.md")"

printf 'short' > "$workdir/short.md"
# shellcheck disable=SC2016
titled_heredoc="$(printf 'gh pr create --title "$(git log -1 --format=%%s)" --body "$(cat <<%s\n%s\nEOF\n)"' "'EOF'" "$over")"
# shellcheck disable=SC2016
heredoc_then_title="$(printf 'gh pr create --body "$(cat <<%s\n%s\nEOF\n)" --title "$(date)"' "'EOF'" "$over")"
expect "caps hook denies heredoc PR body when title holds substitution" "$pr_over" "$(pr_reason "$titled_heredoc")"
expect "caps hook denies heredoc PR body when later title holds substitution" "$pr_over" "$(pr_reason "$heredoc_then_title")"
expect "caps hook denies PR body when repository follows pr" "$pr_over" "$(pr_reason "gh pr -R o/r create --body $over")"
expect "caps hook denies PR body when long repository option follows pr" "$pr_over" "$(pr_reason "gh pr --repo o/r edit 7 --body $over")"
expect "caps hook denies PR body file under home directory" "$pr_over" "$(HOME="$workdir" pr_reason "gh pr create -F '~/over.md'")"
expect "caps hook denies PR body when single quoted text holds backticks" "PR body is 803 chars" "$(pr_reason "gh pr create --body '\`a\`$(text_of 800)'")"
expect "caps hook denies PR body file when only later command names it" "$pr_over" "$(pr_reason "gh pr create -F over.md && wc -c over.md")"
expect "caps hook denies PR body file when earlier command names longer file name" "$pr_over" "$(pr_reason "cat left-over.md; gh pr create -F over.md")"

for command in "echo short > over.md && gh pr create -F over.md" \
  "printf short | tee $workdir/over.md; gh pr edit 7 -F over.md" \
  "cat > over.md <<EOF
short
EOF
gh pr create --body-file $workdir/over.md" \
  "echo short > over.md; bash -c 'gh pr create -F over.md'"; do
  expect "caps hook passes PR body file when earlier command names it: $command" "" "$(pr_reason "$command")"
  expect "caps hook reports unchecked body when earlier command names file: $command" "$unchecked" "$(pr_stderr "$command")"
done

for command in "wc -m $workdir/over.md && gh pr edit 7 -F $workdir/over.md" \
  "wc -m $workdir/over.md; gh pr edit 7 -F $workdir/over.md" \
  "cat over.md | head -5; tail over.md; grep -c p over.md; ls -l over.md; gh pr create -F over.md" \
  "cat over.md > copy.txt 2>/dev/null && gh pr create -F over.md" \
  "bash -c 'wc -m over.md'; gh pr create -F over.md" \
  "bash -c 'gh pr create -F over.md'"; do
  expect "caps hook denies PR body file when earlier command only reads it: $command" "$pr_over" "$(pr_reason "$command")"
done

for command in "cat > $workdir/over.md <<EOF && gh pr edit 7 -F $workdir/over.md
short
EOF" \
  "sed -i s/p/q/ $workdir/over.md && gh pr edit 7 -F $workdir/over.md" \
  "head -1 short.md >> \"$workdir/over.md\"; gh pr create -F over.md" \
  "python3 <<EOF
open('over.md', 'w')
EOF
gh pr create -F over.md" \
  "bash -c 'echo short > \"\$1\"' x over.md; gh pr create -F over.md"; do
  expect "caps hook passes PR body file when earlier command may write it: $command" "" "$(pr_reason "$command")"
  expect "caps hook reports unchecked body when earlier command may write file: $command" "$unchecked" "$(pr_stderr "$command")"
done

# shellcheck disable=SC2016
for value in '"$(cat short.md) Closes #1"' '"$(cat a)$(cat b)"' '"$A$B"' '"${A} $B"' '"`cat a` Closes #1"' "\"\$(cat <<EOF
$over
EOF
) Closes #1\""; do
  expect "caps hook passes PR body when shell has yet to expand $value" "" "$(pr_reason "gh pr create --body $value")"
  expect "caps hook reports unchecked body when shell has yet to expand $value" "$unchecked" "$(pr_stderr "gh pr create --body $value")"
done

# The synthesis body cap on a bot-review.yml run.
approve="gh workflow run bot-review.yml -f pr=7 -f event=APPROVE"
synth_text() { printf 's%.0s' $(seq 1 "$1"); }
two_lines="$(synth_text 450)
$(synth_text 449)"
with_apostrophe="it's $(synth_text 895)"
printf '%s' "$(synth_text 301)" > "$workdir/verdict.md"
# shellcheck disable=SC2016
synth_heredoc="$(printf '%s -f body="$(cat <<%s\n%s\nEOF\n)"' "$approve" "'EOF'" "$(synth_text 301)")"
# shellcheck disable=SC2016
synth_quoted="$(printf 'git commit -m "$(cat <<%s\ndocs: how bot-review.yml -f body=%s reads\nEOF\n)"' "'EOF'" "$(synth_text 301)")"

expect "caps hook passes synthesis body when it is at cap" "" "$(pr_reason "$approve -f body=\"$(synth_text 300)\"")"
expect "caps hook denies synthesis body when it is over cap" "Synthesis verdict body is 301 chars" "$(pr_reason "$approve -f body=\"$(synth_text 301)\"")"
expect "caps hook measures whole synthesis body when it has line break" "body is 900 chars" "$(pr_reason "$approve -f body=\"$two_lines\"")"
expect "caps hook measures whole synthesis body when it has apostrophe" "body is 900 chars" "$(pr_reason "$approve -f body=\"$with_apostrophe\"")"

for field in "-f body=" "-fbody=" "--raw-field body=" "--raw-field=body=" "-F body=" "--field=body="; do
  expect "caps hook denies synthesis body when command uses $field" "body is 301 chars" "$(pr_reason "$approve $field$(synth_text 301)")"
done
expect "caps hook denies synthesis body from heredoc when over cap" "body is 301 chars" "$(pr_reason "$synth_heredoc")"
expect "caps hook denies synthesis body from file field when over cap" "body is 301 chars" "$(pr_reason "$approve -F body=@verdict.md")"
expect "caps hook passes other workflow when body is over cap" "" "$(pr_reason "gh workflow run release.yml -f body=$(synth_text 301)")"
expect "caps hook passes commit when message quotes review run" "" "$(pr_reason "$synth_quoted")"

# shellcheck disable=SC2016
for input in '-f body="$VERDICT"' '-F body=@missing.md' '--json'; do
  expect "caps hook passes synthesis run when body is unreadable: $input" "" "$(pr_reason "$approve $input")"
  expect "caps hook reports unchecked synthesis body on stderr: $input" "a synthesis body could not be read" "$(pr_stderr "$approve $input")"
done

echo "caps: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
