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
# Every pr view answers with the head branch the test named.
echo "$FAKE_HEAD_BRANCH"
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
expect "clean worktree removed" "worktree: removed $work/trees/feat/clean" "$(approve_call 7 | run)"
check "clean worktree gone" "[ ! -d '$work/trees/feat/clean' ]"
check "harness branch deleted" "! git -C '$WATCH_MAIN_TREE' rev-parse --verify -q refs/heads/worktree-agent-clean"
check "head branch kept" "git -C '$WATCH_MAIN_TREE' rev-parse --verify -q refs/heads/feat/clean >/dev/null"

export FAKE_HEAD_BRANCH=feat/import
add_worktree feat/import
echo changed >> "$work/trees/feat/import/icon.png.import"
expect "import churn restored then removed" "worktree: removed" "$(approve_call 8 | run)"
check "import worktree gone" "[ ! -d '$work/trees/feat/import' ]"

export FAKE_HEAD_BRANCH=feat/dirty
add_worktree feat/dirty
echo changed >> "$work/trees/feat/dirty/file.txt"
expect "real change left alone" "is dirty, left alone" "$(approve_call 9 | run)"
check "dirty worktree kept" "[ -d '$work/trees/feat/dirty' ]"
check "dirty harness branch kept" "git -C '$WATCH_MAIN_TREE' rev-parse --verify -q refs/heads/worktree-agent-dirty >/dev/null"

export FAKE_HEAD_BRANCH=feat/none
git -C "$WATCH_MAIN_TREE" branch feat/none
expect "no worktree" "worktree: none for 'feat/none'" "$(approve_call 10 | run)"

export FAKE_HEAD_BRANCH=feat/maintree
git -C "$WATCH_MAIN_TREE" switch -q -c feat/maintree
expect "branch on the main tree" "checked out in the main tree, left alone" "$(approve_call 11 | run)"
check "main tree still on the branch" "[ \"\$(git -C '$WATCH_MAIN_TREE' branch --show-current)\" = feat/maintree ]"
git -C "$WATCH_MAIN_TREE" switch -q main

export FAKE_HEAD_BRANCH=feat/dirty
expect "request changes does nothing" "" "$(tool_call 'gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body=x' | run)"
expect "dismiss does nothing" "" "$(tool_call 'gh workflow run bot-review.yml -f pr=9 -f event=DISMISS' | run)"
expect "another workflow does nothing" "" "$(tool_call 'gh workflow run test.yml -f pr=9 -f event=APPROVE' | run)"
expect "body quoting an approve does nothing" "" "$(tool_call "gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body='gh workflow run bot-review.yml -f event=APPROVE -f pr=1'" | run)"
expect "echoing the words does nothing" "" "$(tool_call 'echo "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"' | run)"
expect "failed approve does nothing" "" "$(jq -n '{tool_name: "Bash", tool_input: {command: "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"}, tool_response: {exit_code: 1}}' | run)"
expect "not a bash call" "" "$(jq -n '{tool_name: "Read", tool_input: {command: "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"}}' | run)"
expect "unparsable input" "" "$(printf 'not json' | run)"
check "dirty worktree still kept after the quiet cases" "[ -d '$work/trees/feat/dirty' ]"

# A gh failure reports and the hook still exits 0.
printf '#!/usr/bin/env bash\nexit 1\n' > "$work/bin/gh"
approve_call 12 | "$hook" >/dev/null
check "gh failure exits 0" "[ $? -eq 0 ]"
expect "gh failure reports" "could not read the head branch" "$(approve_call 12 | run)"

git -C "$WATCH_MAIN_TREE" worktree prune
find "$work" -type f -delete
find "$work" -depth -type d -empty -delete
echo "approve-cleanup hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
