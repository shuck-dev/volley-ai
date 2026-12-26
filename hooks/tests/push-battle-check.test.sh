#!/usr/bin/env bash
# Covers push-battle-check.py over a scratch repository and remote. Every fixture is invented.
# The single-quoted programs are jq, whose variables the shell must leave alone.
# shellcheck disable=SC2016
set -uo pipefail

unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX

hook="$(cd "$(dirname "$0")/.." && pwd)/push-battle-check.py"
work="$(mktemp -d)"
repository="$work/tooling"
transcript="$work/session.jsonl"
passed=0
failed=0
trap 'rm -r -f "$work"' EXIT

export VOLLEY_BATTLE_REPOSITORIES="$repository"

git init -q --bare "$work/remote.git"
git init -q -b main "$repository"
git -C "$repository" remote add origin "$work/remote.git"

commit() {
  local path

  for path in "$@"; do
    mkdir -p "$repository/$(dirname "$path")"
    echo "$RANDOM $RANDOM" >> "$repository/$path"
  done
  git -C "$repository" add -A
  git -C "$repository" -c user.name=t -c user.email=t@t commit -qm "change $1"
  git -C "$repository" rev-parse HEAD
}

push() { git -C "$repository" push -q origin main; }

bash_call() {
  jq -nc --arg command "$1" --arg at "$(date -u -d "${2:-1 minute ago}" +%Y-%m-%dT%H:%M:%SZ)" \
    '{type: "assistant", timestamp: $at, message: {content: [{type: "tool_use", id: "b", name: "Bash", input: {command: $command}}]}}'
}

agent() {
  jq -nc --arg type "$1" --arg prompt "$2" \
    '{type: "assistant", message: {content: [{type: "tool_use", id: "r", name: "Agent", input: {subagent_type: $type, prompt: $prompt}}]}}'
}

run() {
  jq -nc --arg path "$transcript" '{hook_event_name: "Stop", session_id: "zz", transcript_path: $path}' |
    VOLLEY_BATTLE_STAMPS="$work/stamps-${1:-$RANDOM$RANDOM}" "$hook"
}

expect() {
  local want="$1" label="$2" contains="$3" output got
  output="$(run "${4:-}")"

  if grep -q '"block"' <<<"$output"; then got=block; else got=allow; fi

  if [ "$got" = "$want" ] && grep -qF -- "$contains" <<<"$output"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL: $label (want $want '$contains', got $output)"
  fi
}

commit README.md > /dev/null
push
base="$(git -C "$repository" rev-parse HEAD)"

bash_call "git push -q" > "$transcript"
hook_commit="$(commit hooks/lamp.sh)"
push
short="tooling@${hook_commit:0:7}"

expect block "an unreviewed tooling push" "$short"
expect block "the first stop with these stamps" "$short" once
expect allow "it blocks once" "" once

command_row() {
  bash_call "$3" > "$transcript"
  expect "$1" "$2" "${4:-}"
}

command_row block "git -C push" "git -C $repository push -q" "$short"
command_row block "a wrapped push" "timeout 30 git push" "$short"
command_row block "a push after a commit" "git commit -m x; git push origin main" "$short"
command_row block "a push after a quoted message" 'git commit -m "tidy the shed" && git push' "$short"
command_row allow "a stash push" "git stash push -q"
command_row allow "push in a commit message" 'git commit -m "fix: run git push later"'
command_row allow "push in a heredoc message" $'git commit -F - <<\'EOF\'\nthen git push\nEOF'
command_row allow "push in echoed text" 'echo "git push"'
command_row allow "push in a comment" "git status # git push"
command_row allow "a branch named push" "git checkout push"

{ bash_call "git push"; agent verifier "Check ${hook_commit:0:7}."; } > "$transcript"
expect block "a verifier is no reviewer" "$short"

{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7} in the tooling repo."; } > "$transcript"
expect allow "a reviewer naming the commit" ""

{ bash_call "git push"; agent ci-and-workflows "Review ${base:0:9}..${hook_commit:0:9}."; } > "$transcript"
expect allow "a reviewer naming the range" ""

{ bash_call "git push"; agent code-quality "Review the hooks."; } > "$transcript"
expect block "a brief naming no commit" "$short"

second="$(commit skills/fence/SKILL.md)"
docs="$(commit trunk_volley/node.md)"
push
{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7}."; } > "$transcript"
expect block "a later push still unnamed" "tooling@${second:0:7}"
{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7} and ${second:0:7}."; } > "$transcript"
expect allow "a memory node needs no reviewer" ""
: "$docs"

agent_commit="$(commit agents/sub/lamp.md)"
minion_commit="$(commit minions/lamp.md)"
push
prose="${second:0:7} ${agent_commit:0:7} ${minion_commit:0:7}"

{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7}."; agent memory-reviewer "Review $prose."; } > "$transcript"
expect allow "a memory reviewer covers skills, agents and minions" ""
{ bash_call "git push"; agent memory-reviewer "Review ${hook_commit:0:7} $prose."; } > "$transcript"
expect block "a memory reviewer does not cover a hook" "$short"
if grep -qF "${second:0:7}" <<<"$(run)"; then failed=$((failed + 1)); echo "FAIL: the skills commit was listed"; else passed=$((passed + 1)); fi

mixed="$(commit skills/fence/SKILL.md scripts/fence.sh)"
plugin_commit="$(commit plugins/lamp.js)"
push
reviewed="${hook_commit:0:7} $prose"

{ bash_call "git push"; agent code-quality "Review $reviewed."; agent memory-reviewer "Review ${mixed:0:7} ${plugin_commit:0:7}."; } > "$transcript"
expect block "a commit touching skills and scripts needs a code reviewer" "tooling@${mixed:0:7}"
expect block "a plugin commit needs a code reviewer" "tooling@${plugin_commit:0:7}"
{ bash_call "git push"; agent code-quality "Review $reviewed ${mixed:0:7} ${plugin_commit:0:7}."; } > "$transcript"
expect allow "a code reviewer covers them all" ""

third="$(commit hooks/kettle.sh)"
push

range_row() {
  { bash_call "git push"; agent code-quality "Review $3."; } > "$transcript"
  expect "$1" "$2" "${4:-}"
}

range_row allow "a range from a tilde suffix" "${hook_commit:0:7}~1..${third:0:7}"
range_row allow "a range from a caret suffix" "${hook_commit:0:7}^..${third:0:7}"
range_row block "a range ending on a suffix leaves its last commit out" "${base:0:7}..${third:0:7}~1" "tooling@${third:0:7}"
range_row allow "a range written with to" "${base:0:7} to ${third:0:7}"
range_row allow "backticked hashes written with to" "\`${base:0:7}\` to \`${third:0:7}\`"
range_row allow "suffixed hashes written with to" "${hook_commit:0:7}^ to ${third}"
range_row block "a suffixed range stopping short" "${hook_commit:0:7}^..${third:0:7}^" "tooling@${third:0:7}"
range_row block "the message asks for full hashes" "the hooks" 'as `old..new` with full hashes'

mkdir -p "$work/session/subagents"
bash_call "echo nothing" > "$transcript"
expect allow "a session that pushed nothing" ""
bash_call "cd $repository && git commit -m x && git push" |
  jq -c '. + {isSidechain: true}' > "$work/session/subagents/agent-a1.jsonl"
expect block "a minion's push counts" "$short"
rm "$work/session/subagents/agent-a1.jsonl"

bash_call "git push" "2 hours ago" > "$transcript"
expect allow "a push command long before is another session's" ""

{ bash_call "git push"; agent code-quality "Review ${base:0:7}..$(git -C "$repository" rev-parse --short HEAD)."; } > "$transcript"
commit hooks/unpushed.sh > /dev/null
expect allow "an unpushed commit is ignored" ""

bash_call "git push" > "$transcript"
VOLLEY_BATTLE_REPOSITORIES="$work/nowhere" expect allow "a missing repository" ""

if grep -qx '{}' <<<"$("$hook" <<<'not json')"; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: unparsable input"; fi

if grep -qx '{}' <<<"$("$hook" <<<'{"transcript_path": "/nonexistent"}')"; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: missing transcript"; fi

echo "push-battle-check: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
