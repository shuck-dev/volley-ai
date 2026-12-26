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

expect block "push check blocks stop when tooling push is unreviewed" "$short"
expect block "push check blocks first stop when it has not blocked yet" "$short" once
expect allow "push check allows second stop when first stop already blocked" "" once

command_row() {
  bash_call "$3" > "$transcript"
  expect "$1" "$2" "${4:-}"
}

command_row block "push check blocks push when git takes -C" "git -C $repository push -q" "$short"
command_row block "push check blocks push when wrapped in timeout" "timeout 30 git push" "$short"
command_row block "push check blocks push when it follows commit" "git commit -m x; git push origin main" "$short"
command_row block "push check blocks push when it follows quoted commit message" 'git commit -m "tidy the shed" && git push' "$short"
command_row allow "push check allows stash push" "git stash push -q"
command_row allow "push check allows commit when message names git push" 'git commit -m "fix: run git push later"'
command_row allow "push check allows commit when heredoc message names git push" $'git commit -F - <<\'EOF\'\nthen git push\nEOF'
command_row allow "push check allows echo of git push" 'echo "git push"'
command_row allow "push check allows command when comment names git push" "git status # git push"
command_row allow "push check allows checkout of branch named push" "git checkout push"

{ bash_call "git push"; agent verifier "Check ${hook_commit:0:7}."; } > "$transcript"
expect block "push check blocks stop when only verifier names commit" "$short"

{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7} in the tooling repo."; } > "$transcript"
expect allow "push check allows stop when reviewer names commit" ""

{ bash_call "git push"; agent ci-and-workflows "Review ${base:0:9}..${hook_commit:0:9}."; } > "$transcript"
expect allow "push check allows stop when reviewer names commit range" ""

{ bash_call "git push"; agent code-quality "Review the hooks."; } > "$transcript"
expect block "push check blocks stop when reviewer brief names no commit" "$short"

second="$(commit skills/fence/SKILL.md)"
docs="$(commit trunk_volley/node.md)"
push
{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7}."; } > "$transcript"
expect block "push check blocks stop when later push is unnamed" "tooling@${second:0:7}"
{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7} and ${second:0:7}."; } > "$transcript"
expect allow "push check allows stop when only memory node is unnamed" ""
: "$docs"

agent_commit="$(commit agents/sub/lamp.md)"
minion_commit="$(commit minions/lamp.md)"
push
prose="${second:0:7} ${agent_commit:0:7} ${minion_commit:0:7}"

{ bash_call "git push"; agent code-quality "Review ${hook_commit:0:7}."; agent memory-reviewer "Review $prose."; } > "$transcript"
expect allow "push check allows stop when memory reviewer names skill, agent and minion commits" ""
{ bash_call "git push"; agent memory-reviewer "Review ${hook_commit:0:7} $prose."; } > "$transcript"
expect block "push check blocks stop when memory reviewer names hook commit" "$short"
if grep -qF "${second:0:7}" <<<"$(run)"; then failed=$((failed + 1)); echo "FAIL: push check omits skills commit from list when memory reviewer names it"; else passed=$((passed + 1)); fi

mixed="$(commit skills/fence/SKILL.md scripts/fence.sh)"
plugin_commit="$(commit plugins/lamp.js)"
push
reviewed="${hook_commit:0:7} $prose"

{ bash_call "git push"; agent code-quality "Review $reviewed."; agent memory-reviewer "Review ${mixed:0:7} ${plugin_commit:0:7}."; } > "$transcript"
expect block "push check blocks commit when it touches skills and scripts without code reviewer" "tooling@${mixed:0:7}"
expect block "push check blocks plugin commit when no code reviewer names it" "tooling@${plugin_commit:0:7}"
{ bash_call "git push"; agent code-quality "Review $reviewed ${mixed:0:7} ${plugin_commit:0:7}."; } > "$transcript"
expect allow "push check allows stop when code reviewer names every commit" ""

third="$(commit hooks/kettle.sh)"
push

range_row() {
  { bash_call "git push"; agent code-quality "Review $3."; } > "$transcript"
  expect "$1" "$2" "${4:-}"
}

range_row allow "push check allows range when it starts from tilde suffix" "${hook_commit:0:7}~1..${third:0:7}"
range_row allow "push check allows range when it starts from caret suffix" "${hook_commit:0:7}^..${third:0:7}"
range_row block "push check blocks range when suffix excludes last commit" "${base:0:7}..${third:0:7}~1" "tooling@${third:0:7}"
range_row allow "push check allows range when written with to" "${base:0:7} to ${third:0:7}"
range_row allow "push check allows range when backticked hashes are joined by to" "\`${base:0:7}\` to \`${third:0:7}\`"
range_row allow "push check allows range when suffixed hashes are joined by to" "${hook_commit:0:7}^ to ${third}"
range_row block "push check blocks range when suffix stops short of last commit" "${hook_commit:0:7}^..${third:0:7}^" "tooling@${third:0:7}"
range_row block "push check blocks stop with request for full hashes when brief names no range" "the hooks" 'as `old..new` with full hashes'

mkdir -p "$work/session/subagents"
bash_call "echo nothing" > "$transcript"
expect allow "push check allows stop when session pushed nothing" ""
bash_call "cd $repository && git commit -m x && git push" |
  jq -c '. + {isSidechain: true}' > "$work/session/subagents/agent-a1.jsonl"
expect block "push check blocks stop when subagent pushed" "$short"
rm "$work/session/subagents/agent-a1.jsonl"

bash_call "git push" "2 hours ago" > "$transcript"
expect allow "push check allows stop when push command is 2 hours old" ""

{ bash_call "git push"; agent code-quality "Review ${base:0:7}..$(git -C "$repository" rev-parse --short HEAD)."; } > "$transcript"
commit hooks/unpushed.sh > /dev/null
expect allow "push check allows stop when unpushed commit is unnamed" ""

bash_call "git push" > "$transcript"
VOLLEY_BATTLE_REPOSITORIES="$work/nowhere" expect allow "push check allows stop when repository is missing" ""

if grep -qx '{}' <<<"$("$hook" <<<'not json')"; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: push check returns empty object when input is unparsable"; fi

if grep -qx '{}' <<<"$("$hook" <<<'{"transcript_path": "/nonexistent"}')"; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL: push check returns empty object when transcript is missing"; fi

echo "push-battle-check: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
