#!/usr/bin/env bash
# Covers deleted-lines.sh over a scratch golden bank. Every fixture is invented.
set -uo pipefail

# A commit hook leaves git variables set that would point the scratch repository at this one.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX

script="$(cd "$(dirname "$0")" && pwd)/deleted-lines.sh"
work="$(mktemp -d)"
bank="$work/golden"
passed=0
failed=0
trap 'rm -r -f "$work"' EXIT

export VOLLEY_GOLDEN_BANK="$bank"

commit() {
  git -C "$bank" add -A
  git -C "$bank" -c user.name=t -c user.email=t@t commit -qm "$1"
  git -C "$bank" rev-parse --short HEAD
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

check_absent() {
  if grep -qF -- "$2" <<<"$3"; then failed=$((failed + 1)); echo "FAIL: $1 (got '$3')"; else passed=$((passed + 1)); fi
}

git init -q "$bank"
printf -- '---\nname: lamps\ntype: feedback\n---\n\nI light the lamps. I trim\nevery wick. I shut the gate.\n\n- Count the crates.\n-- dashes stay\n' > "$bank/node.md"
printf 'kept = 1\ndropped = 2\n' > "$bank/tool.py"
printf 'This file goes. All of it.\n' > "$bank/old.md"
first="$(commit first)"

printf -- '---\nname: lamps\ntype: feedback\n---\n\nI light the lamps. I shut\nthe gate.\n\n- Count the crates.\n-- dashes stay\n' > "$bank/node.md"
second="$(commit "cut one sentence")"
listing="$("$script" "$second")"
check "script lists removed sentence with line when sentence is cut" "node.md:6: I trim every wick." "$listing"
check_absent "script leaves out kept sentence when its line is rewrapped" "I shut the gate." "$listing"
check_absent "script leaves out kept sentence when it shares changed line" "I light the lamps." "$listing"
check "script heads list with commit subject" "$second cut one sentence" "$listing"

printf -- '---\nname: lamps\ntype: feedback\n---\n\nI light the lamps.\nI shut the gate.\n\n- Count the crates.\n-- dashes stay\n' > "$bank/node.md"
check "script reports nothing removed when commit only rewraps" "(no removed sentences)" "$("$script" "$(commit rewrap)")"

printf 'kept = 1\n' > "$bank/tool.py"
check "script lists removed line when file is code" "tool.py:2: dropped = 2" "$("$script" "$(commit code)")"

rm "$bank/old.md"
listing="$("$script" "$(commit delete)")"
check "script lists first sentence when file is deleted" "old.md:1: This file goes." "$listing"
check "script lists each sentence when file is deleted" "old.md:1: All of it." "$listing"

git -C "$bank" mv node.md moved.md
check "script reports nothing removed when commit renames file" "(no removed sentences)" "$("$script" "$(commit rename)")"

check "script reports nothing removed when commit is root" "(no removed sentences)" "$("$script" "$first")"
check "script lists removed sentence when given several commits" "I trim every wick." "$("$script" "$first" "$second")"

"$script" --output=x >/dev/null 2>&1
check "script exits 1 when argument is option" "1" "$?"
"$script" >/dev/null 2>&1
check "script exits 2 when it gets no argument" "2" "$?"
check "script lists good commit when another commit is bad" "I trim" "$("$script" 0000000 "$second" 2>/dev/null)"

echo "deleted-lines: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
