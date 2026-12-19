#!/usr/bin/env bash
# Tests for usage-hook.sh, scan.sh logging and usage-report.sh against a fixture bank.
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
temporary_directory="$(mktemp -d)"
trap 'rm -rf "$temporary_directory"' EXIT

export VOLLEY_USAGE_LOG="$temporary_directory/usage/usage.jsonl"
export VOLLEY_USAGE_GOLDEN="$temporary_directory/gold"
export VOLLEY_USAGE_WORKING="$temporary_directory/work"
mkdir -p "$temporary_directory/gold/trunk_a" "$temporary_directory/work/trunk_a" "$temporary_directory/gold/skills/demo"

printf -- '---\nname: feedback_named\nmetadata:\n  node_type: memory\n---\nbody keyword\n' >"$temporary_directory/gold/trunk_a/feedback_named.md"
cp "$temporary_directory/gold/trunk_a/feedback_named.md" "$temporary_directory/work/trunk_a/feedback_named.md"
printf -- '---\nmetadata:\n  node_type: memory\n---\nbody\n' >"$temporary_directory/gold/trunk_a/project_unnamed.md"
printf -- '---\nname: unread_one\nmetadata:\n  node_type: memory\n---\nbody\n' >"$temporary_directory/gold/trunk_a/feedback_unread.md"
printf -- '---\nname: second_boot\nmetadata:\n  node_type: memory\n---\nbody\n' >"$temporary_directory/gold/trunk_a/feedback_second_boot.md"
cp "$temporary_directory/gold/trunk_a/feedback_second_boot.md" "$temporary_directory/work/trunk_a/feedback_second_boot.md"
printf -- '---\nname: titled_link\nmetadata:\n  node_type: memory\n---\nbody\n' >"$temporary_directory/gold/trunk_a/feedback_titled.md"
cp "$temporary_directory/gold/trunk_a/feedback_titled.md" "$temporary_directory/work/trunk_a/feedback_titled.md"
printf -- '---\nname: demo\n---\nskill body\n' >"$temporary_directory/gold/skills/demo/SKILL.md"
printf '# Memory\n\n## Orientation\n\n[x](trunk_a/feedback_unread.md) is it.\n' >"$temporary_directory/gold/MEMORY.md"
printf '# Memory\n\n## Boot\n\n1. **Render**\n\n2. **Read the reflexes**\n   [y](trunk_a/feedback_second_boot.md "Resident reflex") too.\n   [z](trunk_a/feedback_titled.md#anchor '"'"'Titled reflex'"'"') as well.\n\n3. **Next**\n' >"$temporary_directory/work/MEMORY.md"

pass=0
fail=0
check() {
  if [ "$2" = "$3" ]; then
    echo "PASS: $1"; pass=$((pass + 1))
  else
    echo "FAIL: $1 (expected '$3', got '$2')"; fail=$((fail + 1))
  fi
}
lines() { [ -f "$VOLLEY_USAGE_LOG" ] && wc -l <"$VOLLEY_USAGE_LOG" || echo 0; }
last() { tail -1 "$VOLLEY_USAGE_LOG" | jq -r "$1"; }
hook() { printf '%s' "$1" | "$DIR/usage-hook.sh"; }

out="$(hook '{"session_id":"s1","tool_name":"Read","tool_input":{"file_path":"'"$temporary_directory"'/gold/trunk_a/feedback_named.md"}}')"
check "hook prints nothing" "$out" ""
check "read in golden bank logs one line" "$(lines)" "1"
check "read logs frontmatter name" "$(last .node)" "feedback_named"
check "read logs kind" "$(last .kind)" "read"
check "main-session read is not a subagent" "$(last .subagent)" "false"

hook '{"session_id":"s1","tool_name":"Read","tool_input":{"file_path":"'"$temporary_directory"'/work/trunk_a/feedback_named.md"}}'
check "same node from the working bank" "$(last .node)" "feedback_named"

hook '{"session_id":"s1","tool_name":"Read","tool_input":{"file_path":"'"$temporary_directory"'/gold/trunk_a/project_unnamed.md"}}'
check "no frontmatter name falls back to relative path" "$(last .node)" "trunk_a/project_unnamed"

hook '{"session_id":"s2","agent_id":"ag1","agent_type":"memory-keeper","tool_name":"Read","tool_input":{"file_path":"'"$temporary_directory"'/gold/trunk_a/feedback_named.md"}}'
check "subagent flagged" "$(last .subagent)" "true"
check "subagent type logged" "$(last .agent_type)" "memory-keeper"
check "subagent id logged" "$(last .agent_id)" "ag1"

hook '{"session_id":"s1","tool_name":"Skill","tool_input":{"skill":"demo"}}'
check "skill load logs kind" "$(last .kind)" "skill"
check "skill load logs name" "$(last .node)" "demo"

before="$(lines)"
hook '{"tool_name":"Read","tool_input":{"file_path":"/etc/hostname"}}'
hook '{"tool_name":"Read","tool_input":{"file_path":"'"$temporary_directory"'/gold/skills/demo/x.sh"}}'
hook '{"tool_name":"Read","tool_input":{"file_path":"'"$temporary_directory"'/gold/usage/note.md"}}'
hook '{"tool_name":"Bash","tool_input":{"command":"ls"}}'
hook 'not json'
hook ''
check "outside the banks, non-md, usage, other tools and junk log nothing" "$(lines)" "$before"
hook 'not json'
check "junk input exits 0" "$?" "0"

mkdir -p "$temporary_directory/gold/scripts/memory"
cp "$DIR/scan.sh" "$DIR/usage-lib.sh" "$temporary_directory/gold/scripts/memory/"
printf -- '---\nname: feedback_absent\nmetadata:\n  node_type: memory\n---\nbody\n' >"$temporary_directory/gold/trunk_a/feedback_absent.md"

scan_out="$("$temporary_directory/gold/scripts/memory/scan.sh" keyword 2>/dev/null)"
check "scan.sh output is untouched" "$scan_out" "$(printf '== keyword\ntrunk_a/feedback_named.md: body keyword')"
check "scan logs one surfaced line per node" "$(grep -c '"kind":"surfaced"' "$VOLLEY_USAGE_LOG")" "1"

report="$("$DIR/usage-report.sh" --days 28)"
check "report counts reads of a node" "$(grep '^feedback_named ' <<<"$report" | awk '{print $2}')" "3"
check "report counts surfaced" "$(grep '^feedback_named ' <<<"$report" | awk '{print $4}')" "1"
check "report counts skill loads" "$(grep '^demo ' <<<"$report" | awk '{print $3}')" "1"
never="$(sed -n '/^Never/,$p' <<<"$report")"
check "report lists a node absent from the log" "$(grep -c 'feedback_absent' <<<"$never")" "1"
check "report lists a golden MEMORY link because it is not boot-read" "$(grep -c 'unread_one' <<<"$never")" "1"
check "report omits the boot-injected titled step-2 node from the never list" "$(grep -c 'second_boot' <<<"$never")" "0"
check "report parses a titled anchor link in step 2" "$(grep -c 'titled_link' <<<"$never")" "0"
check "report omits the skill that was loaded" "$(grep -c 'demo' <<<"$never")" "0"
missing_never="$(VOLLEY_USAGE_WORKING="$temporary_directory/no-work" "$DIR/usage-report.sh" --days 28 | sed -n '/^Never/,$p')"
check "missing working copy leaves only MEMORY boot-injected" "$(grep -c 'titled_link' <<<"$missing_never")" "1"

before="$(lines)"
hook '{"session_id":"s3","cwd":"'"$temporary_directory"'/gold","tool_name":"Bash","tool_input":{"command":"cat '"$temporary_directory"'/gold/trunk_a/feedback_named.md"}}'
check "bash cat of one node logs one read" "$(( $(lines) - before ))" "1"
check "bash cat logs the node name" "$(last .node)" "feedback_named"
check "bash cat logs kind read" "$(last .kind)" "read"

before="$(lines)"
out="$(hook '{"session_id":"s3","cwd":"/","tool_name":"Bash","tool_input":{"command":"cat '"$temporary_directory"'/gold/trunk_a/feedback_named.md; cat '"$temporary_directory"'/gold/trunk_a/feedback_unread.md && head -n 5 '"$temporary_directory"'/gold/trunk_a/feedback_second_boot.md | tail -3 '"$temporary_directory"'/gold/trunk_a/project_unnamed.md"}}')"
check "chained cats log each node" "$(( $(lines) - before ))" "4"
check "bash hook prints nothing" "$out" ""

before="$(lines)"
hook '{"session_id":"s3","cwd":"/","tool_name":"Bash","tool_input":{"command":"cd '"$temporary_directory"'/gold/trunk_a && cat feedback_unread.md"}}'
check "cd dir && cat rel.md resolves" "$(( $(lines) - before ))" "1"
check "cd-resolved read logs the node" "$(last .node)" "unread_one"

before="$(lines)"
hook '{"session_id":"s3","cwd":"'"$temporary_directory"'/gold/trunk_a","tool_name":"Bash","tool_input":{"command":"cat feedback_unread.md"}}'
check "relative path resolves against cwd" "$(( $(lines) - before ))" "1"

printf 'readme\n' >"$temporary_directory/README.md"
mkdir -p "$temporary_directory/gold/usage"; printf 'x\n' >"$temporary_directory/gold/usage/note.md"
before="$(lines)"
hook '{"cwd":"'"$temporary_directory"'/gold/trunk_a","tool_name":"Bash","tool_input":{"command":"cat /etc/hostname.md README.md"}}'
hook '{"cwd":"/","tool_name":"Bash","tool_input":{"command":"cat '"$temporary_directory"'/gold/usage/note.md"}}'
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
hook '{"cwd":"'"$temporary_directory"'/gold/trunk_a","tool_name":"Bash","tool_input":{"command":"cat *.md; cat \"$X.md\"; cat feedback_unread.md > out.md"}}'
check "outside-bank README, usage, globs and expansions log nothing except the real read" "$(( $(lines) - before ))" "1"

before="$(lines)"
hook '{"cwd":"'"$temporary_directory"'/gold/trunk_a","tool_name":"Bash","tool_input":{"command":"grep body feedback_unread.md; ls trunk_a/feedback_unread.md"}}'
check "non-cat bash command logs nothing" "$(lines)" "$before"

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
