#!/usr/bin/env bash
# Covers deleted-lines.sh and hooks/deleted-lines-report.py over two scratch banks.
set -uo pipefail

# A commit hook leaves git variables set that would point the scratch repositories at this one.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX

root="$(cd "$(dirname "$0")/../.." && pwd)"
script="$root/scripts/memory/deleted-lines.sh"
hook="$root/hooks/deleted-lines-report.py"
work="$(mktemp -d)"
passed=0
failed=0
trap 'rm -r "$work"' EXIT

export VOLLEY_MEMORY_BANKS="$work/golden:$work/copy"
export VOLLEY_DELETED_LINES_DIR="$work/state"

commit_file() {
  printf '%s' "$2" > "$1/node.md"
  git -C "$1" add node.md
  git -C "$1" -c user.name=t -c user.email=t@t commit -qm "$3"
  git -C "$1" rev-parse --short HEAD
}

check() {
  local label="$1" want="$2" got="$3"

  if grep -qF -- "$want" <<<"$got"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL: $label (want '$want', got '$got')"
  fi
}

check_empty() {
  if [ -z "$2" ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: $1 (got '$2')"; fi
}

for bank in golden copy; do git init -q "$work/$bank"; done

commit_file "$work/golden" $'keep\n-- dashes\n**Never fake a verdict.**\n' first > /dev/null
golden="$(commit_file "$work/golden" $'keep\nnew line\n' second)"
commit_file "$work/copy" $'old copy line\n' first > /dev/null
copy="$(commit_file "$work/copy" $'old copy line\nadded\n' second)"

listing="$("$script" "$work/golden" "$golden")"
check "deleted line with its number" "node.md:3: **Never fake a verdict.**" "$listing"
check "a line starting with dashes" "node.md:2: -- dashes" "$listing"
check "the subject heads the list" "$golden second" "$listing"
check "only additions" "(no deleted lines)" "$("$script" "$work/copy" "$copy")"

"$script" "$work/golden" --output=x >/dev/null 2>&1
check "an option is not a commit" "1" "$?"
"$script" "$work/golden" >/dev/null 2>&1
check "usage" "2" "$?"
check "a bad commit still lists the good one" "Never fake" "$("$script" "$work/golden" 0000000 "$golden" 2>/dev/null)"

stop() {
  jq -nc --arg type "$1" --arg report "$2" --arg path "${3:-}" \
    '{hook_event_name: "SubagentStop", session_id: "s", agent_id: "a1", agent_type: $type,
      last_assistant_message: $report, agent_transcript_path: $path}' | "$hook"
}

deliver() {
  jq -nc --arg event "$1" --argjson extra "${2:-null}" \
    '{hook_event_name: $event, session_id: "s"} + ($extra // {})' | "$hook"
}

check_empty "SubagentStop says nothing to the minion" "$(stop memory-keeper "Landed $golden and $copy, deadbee too.")"
check_empty "a minion's own event takes nothing" "$(deliver PostToolUse '{"agent_id": "a2"}')"
out="$(deliver UserPromptSubmit)"
check "the list reaches the dispatcher" "Never fake a verdict." "$out"
check "both banks" "$work/copy $copy" "$out"
check "the event is named" '"hookEventName": "UserPromptSubmit"' "$out"
check_empty "delivered once" "$(deliver Stop)"

stop code-quality "$golden"
check_empty "other agents are ignored" "$(deliver Stop)"

stop memory-keeper "Nothing to land."
check "no commit is said" "names no commit" "$(deliver Stop)"

jq -nc --arg text "Landed $golden." \
  '{message: {content: [{type: "tool_use", name: "SubagentHandback", input: {message: $text}}]}}' > "$work/agent.jsonl"
stop memory-keeper "" "$work/agent.jsonl"
check "a handed-back report is read" "Never fake a verdict." "$(deliver PostToolUse)"

commit_file "$work/golden" "$(seq -f 'a long line of golden text number %g' 400)" long > /dev/null
long="$(commit_file "$work/golden" $'short\n' cut)"
stop memory-keeper "$long"
out="$(deliver Stop)"
check "a long list points at the full one" "full-list.txt" "$out"
check "the full one holds the last line" "number 400" "$(cat "$work/state/s/full-list.txt")"

check_empty "unparsable input" "$(printf 'x' | "$hook" 2>/dev/null)"

echo "deleted-lines: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
