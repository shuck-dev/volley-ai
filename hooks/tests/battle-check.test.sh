#!/usr/bin/env bash
set -uo pipefail

# A commit hook leaves git variables set that would point the scratch repositories at this one.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX

hook="$(cd "$(dirname "$0")/.." && pwd)/battle-check.py"
work="$(mktemp -d)"
export VOLLEY_BATTLE_STAMPS="$work/stamps"
transcript="$work/transcript.jsonl"
passed=0
failed=0

mkdir -p "$work/bin"
cat > "$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
# Open PRs by head branch; any other head has none open (its PR merged).
case "$*" in
  *"--state open"*"--head"*|*"--head"*"--state open"*) ;;
  *) echo 1352; exit 0 ;;
esac
case "$*" in
  *"--head feature/1-x "*) echo 1350 ;;
  *"--head other/branch "*) echo 1360 ;;
esac
STUB
chmod +x "$work/bin/gh"
oldpath="$PATH"
export PATH="$work/bin:$PATH"

decide() {
  local output
  output="$(jq -n --arg path "$transcript" '{transcript_path: $path, session_id: "test"}' | "$hook")"

  if grep -q '"block"' <<<"$output"; then
    echo block
  else
    echo allow
  fi
}

expect() {
  local want="$1" label="$2"
  local got
  got="$(decide)"

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

expect_empty_object() {
  local label="$1" output
  output="$(jq -n --arg path "$transcript" '{transcript_path: $path, session_id: "test"}' | "$hook" 2>&1)"

  if [ "$output" = "{}" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted {} and nothing else, got: $output"
  fi
}

fresh() {
  : > "$transcript"
  find "$VOLLEY_BATTLE_STAMPS" -type f -delete 2>/dev/null
}

create() {
  local title="$1" number="$2" suffix="${4:-}" out="${5:-https://github.com/shuck-dev/volley/pull/$2}"
  jq -nc --arg command "git push && gh pr create --draft --title \"$title\" --body \"x\"$suffix" --arg id "create$number" --arg cwd "$work" --arg branch "${CREATE_BRANCH:-feature/1-x}" \
    '{type: "assistant", cwd: $cwd, gitBranch: $branch, message: {content: [{type: "tool_use", name: "Bash", id: $id, input: {command: $command}}]}}' >> "$transcript"
  jq -nc --arg out "$out" --arg id "create$number" --argjson error "${3:-false}" \
    '{type: "user", message: {content: [{type: "tool_result", tool_use_id: $id, is_error: $error, content: $out}]}}' >> "$transcript"
}

agent() {
  jq -nc --arg type "$1" --arg prompt "$2" --argjson side "${3:-false}" \
    '{type: "assistant", isSidechain: $side, message: {content: [{type: "tool_use", name: "Agent", id: "agent", input: {subagent_type: $type, description: "x", prompt: $prompt}}]}}' >> "$transcript"
}

# A reviewer launched by the Agent tool, with the launch result that carries its agent id.
launch() {
  local type="$1" agent_id="$2" name="${3:-}"
  jq -nc --arg type "$type" --arg id "launch$agent_id" --arg name "$name" \
    '{type: "assistant", message: {content: [{type: "tool_use", name: "Agent", id: $id, input: ({subagent_type: $type, description: "x", prompt: "Review the diff"} + (if $name == "" then {} else {name: $name} end))}]}}' >> "$transcript"
  jq -nc --arg id "launch$agent_id" --arg text "Async agent launched successfully.\nagentId: $agent_id (internal ID)" \
    '{type: "user", message: {content: [{type: "tool_result", tool_use_id: $id, content: [{type: "text", text: $text}]}]}}' >> "$transcript"
}

# A message resumed into a running agent.
send() {
  jq -nc --arg to "$1" --arg message "$2" --argjson side "${3:-false}" --arg summary "${4:-y}" \
    '{type: "assistant", isSidechain: $side, message: {content: [{type: "tool_use", name: "SendMessage", id: "send", input: {to: $to, summary: $summary, message: $message}}]}}' >> "$transcript"
}

user_says() {
  jq -nc --arg text "$1" '{type: "user", message: {content: $text}}' >> "$transcript"
}

fresh
expect allow "battle check allows stop when session is empty"

fresh; create "refactor: one price" 1313
expect block "battle check blocks stop when refactor PR has no reviewer"
expect allow "battle check allows second stop when same PR was asked once"

fresh; create "refactor: one price" 1313; user_says "did you playtest?"
expect block "battle check blocks stop when later user message follows unreviewed PR"

fresh; create "feat!: wipe saves" 20
expect block "battle check blocks stop when breaking feature PR is unreviewed"

fresh; create "docs: branch rule" 1314
expect block "battle check blocks stop when docs PR is unreviewed"

fresh; create "test: upgrade rules" 1352
expect block "battle check blocks stop when test PR is unreviewed"

fresh; create "chore: tidy" 21
expect block "battle check blocks stop when sweep PR has no reviewer"

reason="$(jq -n --arg path "$transcript" '{transcript_path: $path, session_id: "test2"}' | "$hook")"

if grep -q "off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer" <<<"$reason"; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (battle check says in block reason that off-stream PR gets one reviewer)"; fi

fresh; create "chore: tidy" 21; agent code-quality "Sweep, reviewed #21"
expect allow "battle check allows stop when reviewer brief names sweep PR"

fresh; create "feat: piped" 1350 false " --head feature/1-x | tail -1" "draft"
expect block "battle check blocks stop when piped create takes number from --head PR"

fresh; create "feat: piped" 1350 false " --head feature/1-x | tail -1" "draft"; agent code-quality "Review PR #1350"
expect allow "battle check allows stop when reviewer names --head PR of piped create"

fresh; create "feat: piped" 1350 false " -R shuck-dev/volley -H feature/1-x | tail -1" "draft"
expect block "battle check blocks stop when piped create uses -R with -H"

fresh; create "refactor: one price" 1313; agent code-quality "Review PR #1313"
expect allow "battle check allows stop when reviewer is dispatched"

fresh; agent code-quality "Review PR #1313"; create "refactor: one price" 1313
expect block "battle check blocks stop when reviewer ran before PR opened"

fresh; create "refactor: one price" 1313; agent general-purpose "Look at #1313"
expect block "battle check blocks stop when agent naming PR is not reviewer"

fresh; create "refactor: one price" 1313; agent code-quality "Review PR #131"
expect block "battle check blocks stop when reviewer names another PR"

fresh; create "fix: one" 30; create "fix: two" 31; agent code-quality "Review #30"
expect block "battle check blocks stop when second of two PRs is unreviewed"

fresh; create "fix: one" 30 true
expect allow "battle check allows stop when create failed"

fresh; create "fix: one" 30; agent code-quality "Review #30" true
expect block "battle check blocks stop when only subagent dispatched reviewer"

fresh; create "feat: piped" 1350 true " | tail -1" "draft"
expect allow "battle check allows stop when piped create failed"

fresh; create "feat: piped" 1350 false " --head feature/1-x | tail -1" "draft"
mkdir -p "$work/nogh"; PATH="$work/nogh:/usr/bin:/bin"
expect allow "battle check allows stop when gh is missing to resolve piped create"
PATH="$work/bin:$oldpath"

fresh; create "feat: piped" 1350 false " | tail -1" "draft"
expect allow "battle check allows stop when piped create has no --head"

fresh; create "feat: piped" 1360 false " --head other/branch | tail -1" "draft"; agent code-quality "Review PR #1350"
expect block "battle check blocks stop when reviewer names session branch PR instead of --head PR"

fresh; create "feat: piped" 1360 false " --head other/branch | tail -1" "draft"; agent code-quality "Review PR #1360"
expect allow "battle check allows stop when reviewer names --head PR"

fresh; create "feat: piped" 1370 false " --head gone/branch | tail -1" "draft"
expect allow "battle check allows stop when head branch has no open PR"

fresh; agent code-quality "Review branch other/branch"; create "feat: piped" 1360 false " --head other/branch | tail -1" "draft"
expect allow "battle check allows stop when reviewer named --head branch before create"

fresh; create "feat: piped" 1360 false " --head other/branch | tail -1" "draft"; agent code-quality "Review (other/branch)."
expect allow "battle check allows stop when reviewer names --head branch after create"

fresh; agent code-quality "Review branch another/branch"; create "feat: piped" 1360 false " --head other/branch | tail -1" "draft"
expect block "battle check blocks stop when reviewer names different branch"

fresh; agent code-quality "Review branch other/bran"; create "feat: piped" 1360 false " --head other/branch | tail -1" "draft"
expect block "battle check blocks stop when reviewer names branch name prefix only"

fresh; agent code-quality "Review branch other/branch-two"; create "feat: piped" 1360 false " --head other/branch | tail -1" "draft"
expect block "battle check blocks stop when reviewer names longer branch"

# The same briefs are pinned in plugins/tests/battle-check.test.js.
piped=" --head other/branch | tail -1"

while IFS='|' read -r want brief; do
  fresh; create "feat: piped" 1360 false "$piped" "draft"; agent code-quality "$brief"
  expect "$want" "battle check ${want}s stop when brief is $brief"
done <<'BRIEFS'
allow|Review `origin/other/branch` in the tree
allow|Review refs/heads/other/branch
allow|Review refs/remotes/origin/other/branch
allow|Run git diff origin/main...origin/other/branch first
block|Run git log other/branch..main
block|Run git diff origin/other/branch...origin/child/branch
block|Review origin/other/branch-two
block|Review origin/other/bran
block|Review upstream-fork/other/branch
block|Review myorigin/other/branch
block|Review origin/other/branch.v2
block|Review other/branch.v2
block|Review origin/other/branch/part
BRIEFS

fresh; create "feat: piped" 1360 false "$piped" "draft"; agent general-purpose "Review origin/other/branch"
expect block "battle check blocks stop when agent naming branch is not reviewer"

fresh; create "feat: piped" 1360 false "$piped" "draft"
expect block "battle check blocks stop when piped PR has no reviewer"

fresh; CREATE_BRANCH=main create "chore: tidy" 21; agent code-quality "Run git diff origin/main...HEAD"
expect block "battle check blocks stop when session on main has no --head"

fresh; CREATE_BRANCH=main create "chore: tidy" 21; agent code-quality "Review #21, git diff origin/main...HEAD"
expect allow "battle check allows stop when reviewer names number of PR from main"

fresh; agent code-quality "Review feature/1-x"; create "chore: tidy" 21
expect allow "battle check allows stop when reviewer names session branch and create has no --head"

fresh; agent code-quality "Review feature/1-xy"; create "chore: tidy" 21
expect block "battle check blocks stop when reviewer names longer session branch"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Review #1694"
expect allow "battle check allows stop when resumed reviewer is addressed by agent id and names PR"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Review PR 1694"
expect allow "battle check allows stop when resumed reviewer brief names PR 1694"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Correction: the PR is #1694, not main"
expect allow "battle check allows stop when correction message names PR"

fresh; create "fix: one" 1694; launch code-quality a1b2c3 cq; send cq "Review #1694"
expect allow "battle check allows stop when reviewer is resumed by name"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send code-quality "Review #1694"
expect allow "battle check allows stop when reviewer is resumed by type"

fresh; launch code-quality a1b2c3; create "fix: one" 1694; send a1b2c3 "Review #1694"
expect allow "battle check allows stop when reviewer is launched before create and resumed after"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Review #1695"
expect block "battle check blocks stop when resumed reviewer names another PR"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Review #16940"
expect block "battle check blocks stop when resumed reviewer names longer number"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send zzzz "Review #1694"
expect block "battle check blocks stop when message goes to unknown agent"

fresh; create "fix: one" 1694; launch general-purpose a1b2c3; send a1b2c3 "Review #1694"
expect block "battle check blocks stop when message goes to launched agent that is not reviewer"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Review #1694" true
expect block "battle check blocks stop when only subagent sent message"

fresh; send a1b2c3 "Review #1694"; create "fix: one" 1694
expect block "battle check blocks stop when message to unknown agent precedes create"

fresh; launch code-quality a1b2c3; send a1b2c3 "Review #1694"; create "fix: one" 1694
expect block "battle check blocks stop when message names PR before it opened"

fresh; create "chore: tidy" 21; launch code-quality a1b2c3; send a1b2c3 "Review feature/1-x"
expect allow "battle check allows stop when resumed reviewer names only session branch"

fresh; create "chore: tidy" 21; launch code-quality a1b2c3; send a1b2c3 "Review feature/1-xy"
expect block "battle check blocks stop when resumed reviewer names longer session branch"

fresh; create "fix: one" 1694; launch general-purpose a1b2c3 code-quality; send code-quality "Review #1694"
expect block "battle check blocks stop when non-reviewer is named after reviewer type"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Review #1695" false "Review #1694"
expect block "battle check blocks stop when only summary names PR and message names another"

fresh; create "fix: one" 1694; launch code-quality a1b2c3; send a1b2c3 "Please look again" false "Review #1694"
expect block "battle check blocks stop when only summary names PR"

fresh; create "fix: one" 1694
printf '%s\n' '{"type": "assistant", "message": {"content": [{"type": "tool_use", "name": "Bash", "id": 7, "input": {"command": ["gh", "pr", "create"]}}]}}' >> "$transcript"
expect_empty_object "battle check returns empty object when transcript row is malformed"

fresh; create "fix: one" 1694
printf '%s\n' '{"type": "assistant", "message": {"content": [{"type": "tool_use", "name": "Agent", "input": {"subagent_type": "code-quality", "prompt": 5}}]}}' >> "$transcript"
expect_empty_object "battle check returns empty object when reviewer brief is not text"

printf 'not json\n' > "$transcript"
expect allow "battle check allows stop when transcript is unparsable"

transcript="$work/missing.jsonl"
expect allow "battle check allows stop when transcript is missing"

find "$work" -type f -delete
find "$work" -depth -type d -empty -delete
echo "battle-check hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
