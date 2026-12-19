#!/usr/bin/env bash
# The issue body cap on save_issue, CreateIssue and UpdateIssue, before the call and after it (a patch has no full body to pre-check).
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

expect "pre: long description denied" "the cap is 600" "$(pre "$(jq -n --arg description "$long" '{description: $description}')" | run)"
expect "pre: short description passes" "" "$(pre "$(jq -n --arg description "$short" '{description: $description}')" | run)"
expect "post: patch over the cap, text response" "now 630 chars" "$(post "$patch" "$(as_text "$long")" | run)"
expect "post: patch over the cap, object response" "now 630 chars" "$(post "$patch" "$(as_object "$long")" | run)"
expect "post: block says to cut back with a full save" "full description" "$(post "$patch" "$(as_text "$long")" | run)"
expect "post: patch under the cap passes" "" "$(post "$patch" "$(as_text "$short")" | run)"
expect "post: state-only save passes" "" "$(post '{"id": "SH-1", "state": "Done"}' "$(as_text "$long")" | run)"
expect "post: unparsable response passes" "" "$(post "$patch" '"saved"' | run)"
expect "post: other tool passes" "" "$(jq -n '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_input: {}, tool_response: {}}' | run)"

# CreateIssue and UpdateIssue are capped like save_issue.
# A CreateIssue response is {"issue": {id, title, identifier}} with no description.
created='{"issue": {"id": "1f42337e-150b-41f6-a4f3-414498ddc976", "title": "A title", "identifier": "SH-1"}}'
created_text="$(jq -n --argjson created "$created" '[{type: "text", text: ($created | tojson)}]')"
long_input="$(jq -n --arg description "$long" '{team: {key: "SH"}, title: "t", description: $description}')"

for tool in mcp__linear__CreateIssue mcp__linear__UpdateIssue; do
  TOOL="$tool"
  expect "$tool pre: long description denied" "the cap is 600" "$(pre "$long_input" | run)"
  expect "$tool pre: short description passes" "" "$(pre "$(jq -n --arg description "$short" '{description: $description}')" | run)"
  expect "$tool pre: no description passes" "" "$(pre '{"id": "SH-1", "state": {"type": "started"}}' | run)"
  expect "$tool post: a create response with no description passes" "" "$(post "$long_input" "$created" | run)"
  expect "$tool post: the same response as a text block passes" "" "$(post "$long_input" "$created_text" | run)"
  expect "$tool post: state-only save passes" "" "$(post '{"id": "SH-1", "state": {"type": "started"}}' "$created" | run)"
done

# An UpdateIssue patch carries no body and its response none, so the saved description is read back from Linear.
TOOL=mcp__linear__UpdateIssue
export PATH="$workdir:$PATH"
export STUB_DESCRIPTION="$long"
expect "UpdateIssue post: a patch with no key passes unchecked" "" "$(post "$patch" "$created" | run)"
LINEAR_API_KEY=test-key
export LINEAR_API_KEY
: > "$STUB_LOG"
expect "UpdateIssue post: a patch over the cap is blocked from the read-back" "now 630 chars" "$(post "$patch" "$created" | run)"
expect "UpdateIssue post: the read-back asks for the issue by id" '"id": "SH-1"' "$(cat "$STUB_LOG")"
expect "UpdateIssue post: a patch under the cap passes" "" "$(post "$patch" "$created" | STUB_DESCRIPTION="$short" run)"
expect "UpdateIssue post: an unreadable description passes" "" "$(post "$patch" "$created" | STUB_FAIL=1 STUB_DESCRIPTION="$long" run)"
expect "UpdateIssue post: a null issue says the read-back failed on stderr" "read-back of the saved issue body failed" "$(post "$patch" "$created" | STUB_NULL_ISSUE=1 STUB_DESCRIPTION="$long" "$hook" 2>&1 >/dev/null)"
expect "UpdateIssue post: a response that carries the body is not read back" "now 630 chars" "$(post "$patch" "$(as_object "$long")" | STUB_DESCRIPTION="$short" run)"
TOOL=mcp__linear__save_issue
: > "$STUB_LOG"
expect "save_issue post: a patch with an empty response is never read back" "" "$(post "$patch" "$created" | STUB_DESCRIPTION="$long" run)"
expect "save_issue post: no request was sent" "" "$(cat "$STUB_LOG")"
unset LINEAR_API_KEY
# UpdateIssue sends `issue: {id}` and a description that is a string or a list of patch and replace operations.
TOOL=mcp__linear__UpdateIssue
operation_input() { jq -n --arg type "$1" --arg value "$2" '{issue: {id: "SH-1"}, description: [{type: $type, value: $value}]}'; }
expect "UpdateIssue pre: a replace operation over the cap is denied" "Issue body is 630 chars" "$(pre "$(operation_input replace "$long")" | run)"
expect "UpdateIssue pre: a replace operation under the cap passes" "" "$(pre "$(operation_input replace "$short")" | run)"
expect "UpdateIssue pre: a patch operation is not measured before the call" "" "$(pre "$(operation_input patch "$long")" | run)"
expect "UpdateIssue post: a replace operation needs no read-back" "" "$(post "$(operation_input replace "$short")" "$created" | STUB_DESCRIPTION="$long" run)"
LINEAR_API_KEY=test-key
export LINEAR_API_KEY
: > "$STUB_LOG"
expect "UpdateIssue post: a patch operation over the cap is blocked from the read-back" "now 630 chars" "$(post "$(operation_input patch "$short")" "$created" | STUB_DESCRIPTION="$long" run)"
expect "UpdateIssue post: the read-back uses issue.id" '"id": "SH-1"' "$(cat "$STUB_LOG")"
expect "UpdateIssue post: a patch operation under the cap passes" "" "$(post "$(operation_input patch "$short")" "$created" | STUB_DESCRIPTION="$short" run)"
unset LINEAR_API_KEY
expect "UpdateIssue post: a patch operation with no key says so on stderr" "not read back" "$(post "$(operation_input patch "$short")" "$created" | "$hook" 2>&1 >/dev/null)"
# The connector renamed save_comment to PostComment and EditComment, which carry the text in `body`.
long_comment="$(printf 'c%.0s' $(seq 1 330))"

for tool in mcp__linear__save_comment mcp__linear__PostComment mcp__linear__EditComment; do
  TOOL="$tool"
  expect "$tool pre: a long comment is denied" "Comment body is 330 chars" "$(pre "$(jq -n --arg body "$long_comment" '{body: $body}')" | run)"
  expect "$tool pre: a short comment passes" "" "$(pre "$(jq -n --arg body "$short" '{body: $body}')" | run)"
  expect "$tool pre: a comment at the cap passes" "" "$(pre "$(jq -n --arg body "$(printf 'c%.0s' $(seq 1 300))" '{body: $body}')" | run)"
  expect "$tool pre: a call with no body passes" "" "$(pre '{"comment": "C-1"}' | run)"
done
TOOL=mcp__linear__CreateComment
expect "an unrelated Linear tool passes" "" "$(pre '{"description": "'"$long"'"}' | run)"

for tool in mcp__linear__createissue mcp__linear__updateissue mcp__linear__postcomment mcp__linear__editcomment mcp__linear__BulkUpdateIssue; do
  TOOL="$tool"
  expect "a near-miss $tool passes" "" "$(pre '{"description": "'"$long"'", "body": "'"$long_comment"'"}' | run)"
done
TOOL=mcp__linear__UpdateIssue
expect "the hook finds linear-issue.py from another directory" "the cap is 600" "$(cd / && pre "$(jq -n --arg description "$long" '{description: $description}')" | run)"
TOOL=Bash
inline_command="gh api repos/o/r/pulls/1/reviews -X POST -d '{\"body\":\"$(printf 'b%.0s' $(seq 1 330))\"}'"
expect "a long inline review comment is denied" "An inline review comment is 330 chars" "$(pre "$(jq -n --arg command "$inline_command" '{command: $command}')" | run)"

echo "caps: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
