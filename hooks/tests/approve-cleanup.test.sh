#!/usr/bin/env bash
set -uo pipefail

# A commit hook leaves git variables set that would point the scratch repositories at this one.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX

hook="$(cd "$(dirname "$0")/.." && pwd)/approve-cleanup.sh"
work="$(mktemp -d)"
passed=0
failed=0

mkdir -p "$work/bin"
cat > "$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
# A pr view answers with that PR's own branch when the test named one, else the shared one.
own_branch="FAKE_HEAD_$3"
echo "${!own_branch:-$FAKE_HEAD_BRANCH}"
STUB
chmod +x "$work/bin/gh"
export PATH="$work/bin:$PATH"
export WATCH_MAIN_TREE="$work/main"

git init -q -b main "$work/origin"
git -C "$work/origin" config user.email test@example.com
git -C "$work/origin" config user.name test
echo texture > "$work/origin/icon.png.import"
echo code > "$work/origin/file.txt"
git -C "$work/origin" add .
git -C "$work/origin" commit -q -m seed
git clone -q "$work/origin" "$work/main"
git -C "$work/main" config user.email test@example.com
git -C "$work/main" config user.name test

# Adds a worktree on a new branch with a commit of its own, plus the harness branch at that commit.
add_worktree() {
  local branch="$1"
  git -C "$WATCH_MAIN_TREE" worktree add -q -b "$branch" "$work/trees/$branch" main
  git -C "$work/trees/$branch" commit -q --allow-empty -m "work on $branch"
  git -C "$WATCH_MAIN_TREE" branch "worktree-agent-${branch#feat/}" "$branch"
}

tool_call() {
  jq -n --arg command "$1" '{tool_name: "Bash", tool_input: {command: $command}, tool_response: {stdout: "", exit_code: 0}}'
}

approve_call() {
  tool_call "gh workflow run bot-review.yml -f pr=$1 -f event=APPROVE -f body='Clean.'"
}

run() {
  "$hook" | jq -r '.hookSpecificOutput | select(.hookEventName == "PostToolUse") | .additionalContext // empty' 2>/dev/null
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

check() {
  local label="$1" condition="$2"

  if eval "$condition"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): $condition"
  fi
}

export FAKE_HEAD_BRANCH=feat/clean
add_worktree feat/clean
expect "cleanup hook removes worktree when it is clean" "worktree: removed $work/trees/feat/clean" "$(approve_call 7 | run)"
check "cleanup hook leaves no folder when worktree is clean" "[ ! -d '$work/trees/feat/clean' ]"
check "cleanup hook deletes harness branch when worktree is clean" "! git -C '$WATCH_MAIN_TREE' rev-parse --verify -q refs/heads/worktree-agent-clean"
check "cleanup hook keeps head branch when worktree is clean" "git -C '$WATCH_MAIN_TREE' rev-parse --verify -q refs/heads/feat/clean >/dev/null"

export FAKE_HEAD_BRANCH=feat/import
add_worktree feat/import
echo changed >> "$work/trees/feat/import/icon.png.import"
expect "cleanup hook removes worktree when only import files changed" "worktree: removed" "$(approve_call 8 | run)"
check "cleanup hook leaves no folder when only import files changed" "[ ! -d '$work/trees/feat/import' ]"

export FAKE_HEAD_BRANCH=feat/dirty
add_worktree feat/dirty
echo changed >> "$work/trees/feat/dirty/file.txt"
expect "cleanup hook leaves worktree alone when tracked file changed" "is dirty, left alone" "$(approve_call 9 | run)"
check "cleanup hook keeps folder when worktree is dirty" "[ -d '$work/trees/feat/dirty' ]"
check "cleanup hook keeps harness branch when worktree is dirty" "git -C '$WATCH_MAIN_TREE' rev-parse --verify -q refs/heads/worktree-agent-dirty >/dev/null"

export FAKE_HEAD_BRANCH=feat/none
git -C "$WATCH_MAIN_TREE" branch feat/none
expect "cleanup hook reports no worktree when branch has none" "worktree: none for 'feat/none'" "$(approve_call 10 | run)"

export FAKE_HEAD_BRANCH=feat/maintree
git -C "$WATCH_MAIN_TREE" switch -q -c feat/maintree
expect "cleanup hook leaves branch alone when main tree has it checked out" "checked out in the main tree, left alone" "$(approve_call 11 | run)"
check "cleanup hook keeps main tree on branch when that branch is approved" "[ \"\$(git -C '$WATCH_MAIN_TREE' branch --show-current)\" = feat/maintree ]"
git -C "$WATCH_MAIN_TREE" switch -q main

export FAKE_HEAD_BRANCH=feat/dirty
expect "cleanup hook stays quiet when event is REQUEST_CHANGES" "" "$(tool_call 'gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body=x' | run)"
expect "cleanup hook stays quiet when event is DISMISS" "" "$(tool_call 'gh workflow run bot-review.yml -f pr=9 -f event=DISMISS' | run)"
expect "cleanup hook stays quiet when workflow is another one" "" "$(tool_call 'gh workflow run test.yml -f pr=9 -f event=APPROVE' | run)"
expect "cleanup hook stays quiet when review body quotes approve command" "" "$(tool_call "gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body='gh workflow run bot-review.yml -f event=APPROVE -f pr=1'" | run)"
expect "cleanup hook stays quiet when command only echoes approve" "" "$(tool_call 'echo "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"' | run)"
expect "cleanup hook stays quiet when approve fails" "" "$(jq -n '{tool_name: "Bash", tool_input: {command: "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"}, tool_response: {exit_code: 1}}' | run)"
expect "cleanup hook stays quiet when tool is not Bash" "" "$(jq -n '{tool_name: "Read", tool_input: {command: "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"}}' | run)"
expect "cleanup hook stays quiet when input is unparsable" "" "$(printf 'not json' | run)"
check "cleanup hook keeps dirty worktree when no command approves it" "[ -d '$work/trees/feat/dirty' ]"

# The same commands are pinned in plugins/tests/approve-cleanup.test.js.
dismiss='gh workflow run bot-review.yml -f pr=21 -f event=DISMISS -f body="Changing the icons."'
# shellcheck disable=SC2016 # the backticks stay literal, as typed
approve='gh workflow run bot-review.yml -f pr=22 -f event=APPROVE -f body="Reviewed at \`3bcd\`; all pass."'
export FAKE_HEAD_21=feat/first FAKE_HEAD_22=feat/second

# Both worktrees are made afresh, the command runs, and each is named as kept or removed.
both_after() {
  local branch

  for branch in first second; do
    [ -d "$work/trees/feat/$branch" ] || git -C "$WATCH_MAIN_TREE" worktree add -q "$work/trees/feat/$branch" "feat/$branch"
  done
  report="$(tool_call "$1" | run)"
  left=""

  for branch in first second; do
    [ ! -d "$work/trees/feat/$branch" ] || left+="$branch "
  done
}

add_worktree feat/first
add_worktree feat/second

both_after "gh pr ready 21 --undo 2>&1 | grep x; $dismiss; $approve && gh pr ready 22 2>&1 | grep x"
check "cleanup hook removes only approved worktree when dismiss precedes approve" "[ \"\$left\" = 'first ' ]"
expect "cleanup hook names approved PR when dismiss precedes approve" "PR #22 approved" "$report"
check "cleanup hook leaves out dismissed PR when dismiss precedes approve" "[[ \"\$report\" != *'#21'* ]]"

both_after "$approve && $dismiss"
check "cleanup hook removes only approved worktree when approve precedes dismiss" "[ \"\$left\" = 'first ' ]"

both_after "gh workflow run bot-review.yml -f pr=21 -f event=APPROVE; $approve"
check "cleanup hook removes both worktrees when command approves two PRs" "[ -z \"\$left\" ]"
expect "cleanup hook reports first PR when command approves two PRs" "PR #21 approved" "$report"
expect "cleanup hook reports second PR when command approves two PRs" "PR #22 approved" "$report"

both_after "$(printf 'gh workflow run bot-review.yml \\\n  -f event=APPROVE \\\n  -f pr=22')"
check "cleanup hook removes worktree when approve command is split over lines" "[ \"\$left\" = 'first ' ]"

both_after "python3 -c 'run(\"gh workflow run bot-review.yml -f pr=21 -f event=APPROVE\")'"
check "cleanup hook keeps both worktrees when approve is quoted in code" "[ \"\$left\" = 'first second ' ]"

both_after $'cat <<EOF\ngh workflow run bot-review.yml -f pr=21 -f event=APPROVE\nEOF'
check "cleanup hook keeps both worktrees when approve is in heredoc" "[ \"\$left\" = 'first second ' ]"

run_22='gh workflow run bot-review.yml -f pr=22 -f event=APPROVE'

while IFS='#' read -r left_after command; do
  both_after "${command//RUN/$run_22}"
  kept="only first worktree"

  if [ "$left_after" = "first second " ]; then kept="both worktrees"; fi
  check "cleanup hook keeps $kept when command is $command" "[ \"\$left\" = '$left_after' ]"
done <<'CASES'
first second #gh pr checks 22 || RUN
first second #if gh pr checks 22 --required; then RUN; fi
first second #if false; then echo no; RUN; fi
first second #if true; then echo yes; else RUN; fi
first second #if true; then if true; then echo in; fi; RUN; fi
first #if true; then echo yes; fi; RUN
first #gh pr ready 22 || true; RUN
first #if RUN; then echo sent; fi
first second #RUN -R shuck-dev/other
first second #RUN --repo=other/volley
first second #RUN -Rshuck-dev/volley-ai
first #RUN -R shuck-dev/volley
first #RUN --repo=shuck-dev/volley
CASES

# A gh failure reports and the hook still exits 0.
printf '#!/usr/bin/env bash\nexit 1\n' > "$work/bin/gh"
approve_call 12 | "$hook" >/dev/null
check "cleanup hook exits 0 when gh fails" "[ $? -eq 0 ]"
expect "cleanup hook reports unread head branch when gh fails" "could not read the head branch" "$(approve_call 12 | run)"

git -C "$WATCH_MAIN_TREE" worktree prune
find "$work" -type f -delete
find "$work" -depth -type d -empty -delete
echo "approve-cleanup hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
