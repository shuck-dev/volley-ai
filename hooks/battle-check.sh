#!/usr/bin/env bash
# Stop hook: a feat, fix, refactor or perf PR this session opened needs a reviewer.
# At least one reviewer agent must go out for it after it opened.
# It blocks the stop once per PR, so a deliberate "needs none" is not asked again.
# Other title types pass: boilerplate is Josh's to review and merge.
#
# It sees a reviewer going out, not the battle finishing.
# It cannot see a PR that a minion opened.
# Fail open: unparseable input never blocks.

set -uo pipefail

input="$(cat)"

allow() { echo '{}'; exit 0; }

transcript_path="$(jq -r '.transcript_path // empty' <<<"$input" 2>/dev/null)"
session_id="$(jq -r '.session_id // "unknown"' <<<"$input" 2>/dev/null)"
stamps="${VOLLEY_BATTLE_STAMPS:-${XDG_RUNTIME_DIR:-/tmp}/volley-battle-check}"

[ -n "$transcript_path" ] && [ -f "$transcript_path" ] || allow

unreviewed="$(jq -Rnr '
  def flat: if type == "array" then map(.text? // "") | join("\n") else tostring end;
  def reviewers: ["code-quality", "gdscript-conventions", "signals-lifecycle",
    "save-format-warden", "test-coverage", "godot-scene", "asset-pipeline",
    "ci-and-workflows", "docs-and-writing", "devils-advocate", "repetition-reviewer"];

  [inputs | fromjson? | select(.isSidechain != true)] as $rows
  | [$rows[] | select(.type == "user") | .message.content | arrays | .[]
      | select(.type == "tool_result" and .is_error != true)
      | {id: .tool_use_id, out: (.content | flat)}] as $results
  | [$rows | to_entries[] | select(.value.type == "assistant") | .key as $at
      | .value.message.content | arrays | .[] | select(.type == "tool_use")
      | {at: $at, name, id, input}] as $uses
  | $uses[]
  | select(.name == "Bash")
  | . as $create
  | ($create.input.command // "") as $command
  | select($command | test("gh\\s+pr\\s+create"))
  | select($command | test("(--title|-t)[ =]+[^a-z]?(feat|fix|refactor|perf)(\\([^)]*\\))?!?:"))
  | ($results[] | select(.id == $create.id) | .out
      | capture("github\\.com/shuck-dev/volley/pull/(?<number>[0-9]+)") | .number) as $number
  | select(
      any($uses[];
        .name == "Agent"
        and .at >= $create.at
        and (.input.subagent_type as $type | reviewers | index($type) != null)
        and (((.input.description // "") + " " + (.input.prompt // ""))
          | test("(^|[^0-9])" + $number + "([^0-9]|$)")))
      | not)
  | $number
' "$transcript_path" 2>/dev/null | sort -u)"

[ -n "$unreviewed" ] || allow

mkdir -p "$stamps" 2>/dev/null || allow

pending=""

for number in $unreviewed; do
  stamp="$stamps/$session_id-$number"

  [ -e "$stamp" ] && continue

  touch "$stamp" 2>/dev/null || allow
  pending="$pending #$number"
done

[ -n "$pending" ] || allow

jq -n --arg pending "$pending" '{
  decision: "block",
  reason: ("battle-check: opened with no reviewer dispatched:" + $pending + ". Load the battle skill and battle it now: a main PR gets its path-matched reviewers, an off-main logic PR gets one code-quality reviewer. If it needs none, say why, then stop.")
}'
