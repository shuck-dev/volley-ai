#!/usr/bin/env bash
# Blocks the stop once per PR when a PR opened this session has no reviewer out.
# It cannot see a PR that a minion opened.

set -uo pipefail

GH_LOOKUP_TIMEOUT_SECONDS=5

input="$(cat)"

allow() { echo '{}'; exit 0; }

transcript_path="$(jq -r '.transcript_path // empty' <<<"$input" 2>/dev/null)"
session_id="$(jq -r '.session_id // "unknown"' <<<"$input" 2>/dev/null)"
stamps="${VOLLEY_BATTLE_STAMPS:-${XDG_RUNTIME_DIR:-/tmp}/volley-battle-check}"

[ -n "$transcript_path" ] && [ -f "$transcript_path" ] || allow

# Every successful `gh pr create` in the session, as {at, number, cwd, branch}.
# The number is null when the output carried no pull URL, as in a piped create.
creates="$(jq -Rnc '
  def flat: if type == "array" then map(.text? // "") | join("\n") else tostring end;

  [inputs | fromjson? | select(.isSidechain != true)] as $rows
  | [$rows[] | select(.type == "user") | .message.content | arrays | .[]
      | select(.type == "tool_result" and .is_error != true)
      | {id: .tool_use_id, out: (.content | flat)}] as $results
  | $rows | to_entries[] | select(.value.type == "assistant") | .key as $at | .value as $row
  | $row.message.content | arrays | .[] | select(.type == "tool_use" and .name == "Bash")
  | . as $create
  | select(($create.input.command // "") | test("gh\\s+pr\\s+create"))
  | ($results[] | select(.id == $create.id) | .out) as $out
  | {at: $at, cwd: $row.cwd, branch: $row.gitBranch,
     command: ($create.input.command // ""),
     number: (($out | capture("github\\.com/shuck-dev/volley/pull/(?<n>[0-9]+)") | .n) // null)}
' "$transcript_path" 2>/dev/null)"

[ -n "$creates" ] || allow

resolved="[]"

while IFS= read -r create; do
  number="$(jq -r '.number // empty' <<<"$create")"
  working_directory="$(jq -r '.cwd // empty' <<<"$create")"
  command="$(jq -r '.command' <<<"$create")"
  head=""
  repo=""

  if [[ "$command" =~ (--head|-H)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    head="${BASH_REMATCH[2]#*:}"
  fi

  if [[ "$command" =~ (--repo|-R)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    repo="${BASH_REMATCH[2]}"
  fi

  if [ -z "$number" ] && [ -n "$head" ] && [ -n "$working_directory" ] && [ -d "$working_directory" ]; then
    number="$(cd "$working_directory" && timeout "$GH_LOOKUP_TIMEOUT_SECONDS" gh pr list ${repo:+-R "$repo"} --head "$head" --state open --json number -q '.[0].number' 2>/dev/null)"
  fi

  [[ "$number" =~ ^[0-9]+$ ]] || continue

  # The branch a reviewer brief can name before the PR number exists.
  branch="$head"

  if [ -z "$branch" ] && [ -n "$working_directory" ] && [ -d "$working_directory" ]; then
    branch="$(git -C "$working_directory" branch --show-current 2>/dev/null)"
  fi

  [ -n "$branch" ] || branch="$(jq -r '.branch // empty' <<<"$create")"

  resolved="$(jq -c --argjson create "$create" --arg number "$number" --arg branch "$branch" '. + [{at: $create.at, number: $number, branch: $branch}]' <<<"$resolved")"
done <<<"$creates"

unreviewed="$(jq -Rnr --argjson creates "$resolved" '
  def reviewers: ["code-quality", "architecture", "gdscript-conventions", "signals-lifecycle",
    "save-format-warden", "test-coverage", "godot-scene", "asset-pipeline",
    "ci-and-workflows", "docs-and-writing", "copy-reviewer", "devils-advocate", "repetition-reviewer"];

  def flat: if type == "array" then map(.text? // "") | join("\n") else tostring end;

  [inputs | fromjson? | select(.isSidechain != true)] as $rows
  | [$rows | to_entries[] | select(.value.type == "assistant") | .key as $at
      | .value.message.content | arrays | .[] | select(.type == "tool_use")
      | {at: $at, id, name, input}] as $uses
  | [$rows[] | select(.type == "user") | .message.content | arrays | .[]
      | select(.type == "tool_result")
      | {id: .tool_use_id, out: (.content | flat)}] as $results
  # A reviewer started by the Agent tool, addressable by its agent id, its name or its type.
  | [$uses[] | select(.name == "Agent" and (.input.subagent_type as $type | reviewers | index($type) != null))
      | . as $use
      | ([$results[] | select(.id == $use.id) | .out | capture("agentId: (?<agent>[A-Za-z0-9]+)") | .agent] + [$use.input.name // empty, $use.input.subagent_type])[]
    ] as $reviewer_targets
  # What each dispatch said: the brief of a new reviewer, or a message resumed into a known one.
  | [$uses[]
      | select(
          (.name == "Agent" and (.input.subagent_type as $type | reviewers | index($type) != null))
          or (.name == "SendMessage" and (.input.to | strings | . as $to | $reviewer_targets | index($to) != null)))
      | {at, brief: (if .name == "SendMessage"
          then (.input.message | strings) // ""
          else (.input.description // "") + " " + (.input.prompt // "") end)}
    ] as $dispatches
  | $creates[] | . as $create
  | ($create.branch | gsub("(?<c>[^A-Za-z0-9_])"; "\\\(.c)")) as $escaped
  | select(
      any($dispatches[];
        .brief as $brief
        | (.at >= $create.at and ($brief | test("(^|[^0-9])" + $create.number + "([^0-9]|$)")))
          or ($escaped != "" and ($brief | test("(^|[^A-Za-z0-9._/-])" + $escaped + "($|[^A-Za-z0-9_/-]|\\.($|[^A-Za-z0-9_/.-]))"))))
      | not)
  | $create.number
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
  reason: ("battle-check: opened with no reviewer dispatched:" + $pending + ". Load the battle skill and battle it now: a main PR gets its path-matched reviewers; an off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer, the best path-matched one, code-quality when nothing narrower fits. Then stop.")
}'
