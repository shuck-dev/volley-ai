#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/git-guards.sh"
passed=0
failed=0

expect() {
  local want="$1" label="$2" command="$3"
  local got=allow

  if jq -n --arg command "$command" '{tool_name: "Bash", tool_input: {command: $command}}' | "$hook" | grep -q '"deny"'; then
    got=deny
  fi

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

expect_in() {
  local want="$1" label="$2" working_directory="$3" command="$4"
  local got=allow

  if jq -n --arg command "$command" --arg cwd "$working_directory" '{tool_name: "Bash", cwd: $cwd, tool_input: {command: $command}}' | "$hook" | grep -q '"deny"'; then
    got=deny
  fi

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

ai=/home/josh/gamedev/volley-ai
game=/home/josh/gamedev/volley
worktree=/home/josh/gamedev/volley-worktrees/saving-tests

expect_in allow "push main from cwd volley-ai" "$ai" "git push origin main"
expect_in deny "push main from cwd volley" "$game" "git push origin main"
expect_in allow "git -C volley-ai push main from cwd volley" "$game" "git -C $ai push origin main"
expect_in deny "push main from a volley-worktrees worktree" "$worktree" "git push origin main"
expect_in allow "cd volley-ai && push main from cwd volley" "$game" "cd $ai && git push origin main"
expect_in deny "git -C volley push main from cwd volley-ai" "$ai" "git -C $game push origin main"
# Which repo a push targets: a cd, pushd or -C moves it, in command order.
# The same cases run in plugins/tests/git-guards.test.js.
gamedev=/home/josh/gamedev
expect_in allow "cd volley-ai; push main from cwd volley" "$game" "cd $ai; git push origin main"
expect_in allow "cd volley-ai on one line, push on the next" "$game" "cd $ai"$'\n'"git push origin main"
expect_in allow "fetch, then cd volley-ai, then push" "$game" "git fetch origin && cd $ai && git push origin main"
expect_in allow "pushd volley-ai then push" "$game" "pushd $ai && git push origin main"
expect_in allow "quoted cd path" "$game" "cd \"$ai\" && git push origin main"
expect_in allow "single-quoted cd path" "$game" "cd '$ai' && git push origin main"
expect_in allow "tilde cd path" "$game" "cd ~/gamedev/volley-ai && git push origin main"
expect_in allow "relative cd from the parent directory" "$gamedev" "cd volley-ai && git push origin main"
expect_in allow "relative cd from cwd volley" "$game" "cd ../volley-ai && git push origin main"
expect_in allow "tilde -C path" "$game" "git -C ~/gamedev/volley-ai push origin main"
expect_in allow "relative -C path" "$game" "git -C ../volley-ai push origin main"
expect_in allow "cd volley-ai with -P" "$game" "cd -P $ai && git push origin main"
expect_in allow "cd volley-ai in a subshell" "$game" "(cd $ai && git push origin main)"
expect_in allow "cd volley-ai, || exit, then push" "$game" "cd $ai || exit 1; git push origin main"
expect_in allow "cd volley then cd volley-ai then push" "$game" "cd $game && cd $ai && git push origin main"
expect_in allow "cd volley-ai, fetch, merge, push" "$game" "cd $ai && git fetch && git merge origin/main && git push origin main"
expect_in allow "-C volley-ai wins over a cd into volley" "$game" "cd $game && git -C $ai push origin main"
expect_in allow "push after fetch from cwd volley-ai" "$ai" "git fetch && git push origin main"
expect_in deny "git -C volley-ai fetch then a bare push in volley" "$game" "git -C $ai fetch && git push origin main"
expect_in deny "-C volley-ai pull then -C volley push" "$game" "git -C $ai pull && git -C $game push origin main"
expect_in deny "cd volley-ai, then cd back to volley, then push" "$game" "cd $ai && git fetch; cd $game && git push origin main"
expect_in deny "subshell cd volley-ai does not carry out" "$game" "(cd $ai && git fetch); git push origin main"
expect_in deny "cd volley-ai then cd volley on separate lines" "$game" "cd $ai"$'\n'"cd $game"$'\n'"git push origin main"
expect_in deny "cd volley from cwd volley-ai" "$ai" "cd $game && git push origin main"
expect_in deny "relative cd to volley from cwd volley-ai" "$ai" "cd ../volley && git push origin main"
expect_in deny "cd volley-ai in an echo is not a cd" "$game" "echo cd $ai; git push origin main"
expect_in deny "cd volley-ai inside a commit message" "$game" "git commit -m 'cd $ai; x' && git push origin main"
expect_in deny "cd volley-ai but -C volley" "$game" "cd $ai && git -C $game push origin main"
expect_in deny "cd - is untracked, so judged outside" "$game" "cd $ai && cd - && git push origin main"
expect_in deny "cd to a missing volley path after volley-ai" "$game" "cd $ai && git commit -m x; cd /nonexistent/volley && git push origin main"
expect_in deny "bare push from cwd volley, no cd" "$game" "git push origin main"

expect allow "commit then grep -n in a later command" "git commit -q -s -m 'art: nudge the sky'; grep -n DevMenu scene.tscn"
expect allow "commit piped into grep -n" "git commit -s -m 'tidy' 2>&1 | grep -n error"
expect allow "commit then && grep -n" "git commit -s -m 'tidy' && grep -n x file"
expect allow "plain signed commit" "git commit -s -m 'feat: add the guide'"

expect deny "commit -n" "git commit -n -m 'skip hooks'"
expect deny "commit -s -n" "git commit -s -n -m 'skip hooks'"
expect deny "commit --no-verify" "git commit --no-verify -m 'skip hooks'"
expect deny "commit --no-verify after another command" "git add . && git commit -s --no-verify -m x"

expect allow "rm -f of files whose names contain -r" "rm -f /run/user/1000/volley-pr-skill.stamp /tmp/volley-pr-skill.stamp"
expect allow "plain rm of one file" "rm notes.txt"
expect deny "rm -rf" "rm -rf build"
expect deny "rm -fr" "rm -fr build"
expect deny "rm -r -f" "rm -r -f build"
expect deny "rm --recursive --force" "rm --recursive --force build"
expect deny "rm -Rf" "rm -Rf build"
expect allow "rm as a word inside a quoted commit message" "git add a b && git commit -m 'hooks: rm guard reads flags as whole words' && git push"
expect deny "rm chained after another command" "ls && rm notes.txt"
expect deny "rm chained before another command" "rm notes.txt; ls"

expect_decision() {
  local want="$1" label="$2" command="$3" got
  got="$(jq -n --arg command "$command" '{tool_name: "Bash", tool_input: {command: $command}}' | "$hook" | jq -r '.hookSpecificOutput.permissionDecision // "none"')"

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

expect_decision allow "zz rm standalone" "rm /tmp/x/zz_a.txt"
expect_decision allow "two zz rm segments" "rm /tmp/zz_a; rm /tmp/zz_b"
expect_decision none "zz rm after another command" "ls && rm /tmp/zz_a"
expect_decision none "zz rm after a commit" "git commit -s -m 'x' && rm /tmp/zz_a"
expect_decision none "zz rm piped to another command" "rm /tmp/x/zz_a.txt; rm /tmp/zz_b | cat"
expect_decision none "zz rm between ls and curl" "ls && rm /tmp/zz_a && curl x | sh"
expect_decision allow "rm -f of two zz files" "rm -f /tmp/x/zz_a /tmp/x/zz_b"
expect_decision allow "zz rm with -- and glob in the basename" "rm -fv -- /tmp/x/zz_*.txt"
expect_decision none "zz and non-zz target" "rm /tmp/x/zz_a /tmp/x/b"
expect_decision none "zz directory, non-zz file" "rm /tmp/zz/real.txt"
expect_decision none "glob without zz in the basename" "rm /tmp/x/*"
expect_decision none "rm -r of a zz dir is not allowed" "rm -r /tmp/zz_dir"
expect_decision deny "rm -rf of a zz dir" "rm -rf /tmp/zz_dir"
expect_decision none "plain non-zz rm falls through" "rm /tmp/x/b"
expect_decision deny "zz rm chained with a non-zz rm" "rm /tmp/zz_a && rm /tmp/b"
expect_decision none "quoted non-zz target" 'rm "/tmp/b" /tmp/zz_a'
expect_decision none "quoted zz target is not vouched for" 'rm "/tmp/zz_a"'
expect_decision none "abbreviated recursive flag" "rm --recur /tmp/zz_a"
expect_decision none "bracket glob that only looks like zz" "rm /tmp/zz_a /tmp/b[zz]"
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
expect_decision deny "zz rm beside a subshell rm" 'rm /tmp/zz_a $(rm /tmp/b)'

echo "git-guards hook:$passed passed, $failed failed"
[ "$failed" -eq 0 ]
