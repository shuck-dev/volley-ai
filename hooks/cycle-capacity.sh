#!/usr/bin/env bash
# Denies a save_issue that files an issue into a future cycle already at or over capacity.
# It also denies a later future cycle while an earlier upcoming cycle still has room.
# The rule: trunk_dev_cycle/feedback_new_issues_skip_the_current_cycle.md.
#
# Capacity is the mean completed count of the last three cycles that completed any work.
# Linear exposes no capacity field, so it is computed from the GraphQL API.
# A cycle's issue count leaves out Duplicate, Canceled and Retired issues.
# A cycle has room when its count is below capacity, so 18 issues against 18.7 leaves room for one.
#
# Allowed without a check: no cycle argument, the current cycle, a cycle the issue is already in, and a past cycle.
# The current cycle takes a started issue and a breaking bug.
# A spike, labelled spike on the issue or in labels or addLabels, skips the earlier-cycle check.
# It looks one cycle further than the default, and that placement is left to judgement.
# An issue in the Open Source Release project takes no cycle at all, so that is denied.
# Every deny ends with a running total of each upcoming cycle, current through last, as "Cycle 20: 17 of 18.7, room for 2".
# Room for N counts the issues that still fit while the count stays under capacity.
# The same script runs on PostToolUse and then reports those totals as additionalContext, counting the issue just saved.
# After the totals, it names each future cycle with room and the source that refills it: the next cycle, or the Vault after the last.
# That is graduation, trunk_dev_cycle/feedback_graduation_refills_upcoming_cycles.md, and the current cycle takes no part in it.
# Fails open, with a note on stderr, when the API cannot be read, so a Linear outage blocks no work.

# shellcheck disable=SC2016 # GraphQL and jq variables are not shell expansions.
set -uo pipefail

LINEAR_API_URL="${LINEAR_API_URL:-https://api.linear.app/graphql}"
CAPACITY_WINDOW=3
# Cycles 12 to 17 show 0 or 2 completed because their issues closed outside Linear's completed category.
MINIMUM_COMPLETED_COUNT=3
NO_CYCLE_PROJECT="Open Source Release"
EXCLUDED_STATE_NAMES='["Duplicate","Canceled","Retired"]'

ISSUE_QUERY='query($id: String!) { issue(id: $id) { team { key } cycle { number } project { name } labels { nodes { name } } } }'
CYCLES_QUERY='
  query($team: String!) {
    teams(filter: {or: [{key: {eqIgnoreCase: $team}}, {name: {eqIgnoreCase: $team}}]}) {
      nodes {
        key
        cycles(includeArchived: true, first: 50) {
          nodes { id number name isActive isFuture completedScopeHistory }
        }
      }
    }
  }'
ISSUES_QUERY='
    query($team: String!, $numbers: [Float!], $after: String) {
      issues(first: 250, after: $after, filter: {team: {key: {eq: $team}}, cycle: {number: {in: $numbers}}}) {
        pageInfo { hasNextPage endCursor }
        nodes { cycle { number } state { name type } }
      }
    }'

input="$(cat)"
running_totals=""

allow() { echo '{}'; exit 0; }
deny() {
  jq -n --arg reason "$1${running_totals:+$'\n'Running totals:$'\n'$running_totals}" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'

  exit 0
}
fail_open() {
  echo "cycle-capacity: $1; allowing the save unchecked" >&2
  allow
}

# Runs one GraphQL query with variables and prints the data object.
# Returns non-zero on any failure.
graphql() {
  local query="$1" variables="$2" response
  response="$(curl -sS --fail -m 15 "$LINEAR_API_URL" \
    -H "Authorization: $LINEAR_API_KEY" \
    -H 'Content-Type: application/json' \
    -d "$(jq -n --arg query "$query" --argjson variables "$variables" '{query: $query, variables: $variables}')")" || return 1
  jq -e '.errors == null and .data != null' <<<"$response" >/dev/null || return 1
  jq -c '.data' <<<"$response"
}

[ "$(jq -r '.tool_name // empty' <<<"$input")" = "mcp__linear__save_issue" ] || allow
event="$(jq -r '.hook_event_name // "PreToolUse"' <<<"$input")"
[ "$event" = "PreToolUse" ] || [ "$event" = "PostToolUse" ] || allow

requested_cycle="$(jq -r '.tool_input.cycle // empty | tostring' <<<"$input")"
[ -n "$requested_cycle" ] || allow

issue_id="$(jq -r '.tool_input.id // empty' <<<"$input")"
team="$(jq -r '.tool_input.team // empty' <<<"$input")"
project="$(jq -r '.tool_input.project // empty' <<<"$input")"
current_cycle_number=""
is_spike="$(jq -r '[.tool_input.labels[]?, .tool_input.addLabels[]?] | any(ascii_downcase == "spike")' <<<"$input")"

if [ -n "$issue_id" ]; then
  [ -n "${LINEAR_API_KEY:-}" ] || fail_open "LINEAR_API_KEY is not set"
  issue_data="$(graphql "$ISSUE_QUERY" \
    "$(jq -n --arg id "$issue_id" '{id: $id}')")" || fail_open "could not read issue $issue_id"
  team="${team:-$(jq -r '.issue.team.key // empty' <<<"$issue_data")}"
  project="${project:-$(jq -r '.issue.project.name // empty' <<<"$issue_data")}"
  current_cycle_number="$(jq -r '.issue.cycle.number // empty' <<<"$issue_data")"
  [ "$(jq -r '[.issue.labels.nodes[]?.name] | any(ascii_downcase == "spike")' <<<"$issue_data")" = "true" ] && is_spike=true
fi

if [ "$event" = "PreToolUse" ] && [ "${project,,}" = "${NO_CYCLE_PROJECT,,}" ]; then
  deny "An issue in the $NO_CYCLE_PROJECT project takes no cycle for now. Save it with the cycle empty."
fi

[ -n "${LINEAR_API_KEY:-}" ] || fail_open "LINEAR_API_KEY is not set"
[ -n "$team" ] || fail_open "the save names no team and no issue to read one from"

cycles_data="$(graphql "$CYCLES_QUERY" "$(jq -n --arg team "$team" '{team: $team}')")" || fail_open "could not read the cycles of team $team"

team_key="$(jq -r '.teams.nodes[0].key // empty' <<<"$cycles_data")"
[ -n "$team_key" ] || fail_open "no team matches $team"
cycles="$(jq -c '.teams.nodes[0].cycles.nodes' <<<"$cycles_data")"

# The requested cycle is a number, a name or an id.
target="$(jq -c --arg requested "$requested_cycle" '
  map(select((.number | tostring) == $requested or .name == $requested or .id == $requested)) | first // empty
' <<<"$cycles")"
[ -n "$target" ] || fail_open "no cycle matches $requested_cycle"

target_number="$(jq -r '.number' <<<"$target")"

if [ "$event" = "PreToolUse" ]; then
  [ "$target_number" != "$current_cycle_number" ] || allow
  [ "$(jq -r '.isFuture' <<<"$target")" = "true" ] || allow
fi

capacity="$(jq -r --argjson window "$CAPACITY_WINDOW" --argjson minimum "$MINIMUM_COMPLETED_COUNT" '
  [ .[] | select(.isFuture == false and .isActive == false)
    | {number, completed: (.completedScopeHistory | last // 0)}
    | select(.completed >= $minimum) ]
  | sort_by(-.number) | .[:$window]
  | if length == 0 then empty else (map(.completed) | add) / length end
' <<<"$cycles")"
[ -n "$capacity" ] || fail_open "no past cycle completed any work to measure capacity from"

candidate_numbers="$(jq -c '[ .[] | select(.isFuture) | .number ] | sort' <<<"$cycles")"
upcoming_numbers="$(jq -c '[ .[] | select(.isFuture or .isActive) | .number ] | sort' <<<"$cycles")"

# Issue count per candidate cycle, paged, with Duplicate, Canceled and Retired issues left out.
issue_counts='{}'
cursor='null'

while :; do
  page="$(graphql "$ISSUES_QUERY" "$(jq -n --arg team "$team_key" --argjson numbers "$upcoming_numbers" --argjson after "$cursor" \
      '{team: $team, numbers: $numbers, after: $after}')")" || fail_open "could not read the issues of the upcoming cycles"
  issue_counts="$(jq -c --argjson page "$page" --argjson excluded "$EXCLUDED_STATE_NAMES" '
    reduce ($page.issues.nodes[] | select((.state.type != "canceled") and ((.state.name | IN($excluded[])) | not))) as $issue
      (.; .[$issue.cycle.number | tostring] += 1)
  ' <<<"$issue_counts")"
  [ "$(jq -r '.issues.pageInfo.hasNextPage' <<<"$page")" = "true" ] || break
  cursor="$(jq -c '.issues.pageInfo.endCursor' <<<"$page")"
done

count_of() { jq -r --arg number "$1" '.[$number] // 0' <<<"$issue_counts"; }
has_room() { jq -n --argjson count "$(count_of "$1")" --argjson capacity "$capacity" '$count < $capacity' | grep -q true; }
room_of() { jq -n --argjson count "$(count_of "$1")" --argjson capacity "$capacity" '[($capacity | ceil) - $count, 0] | max'; }

# One line per upcoming cycle: its count against capacity and how many more issues fit under it.
running_totals="$(jq -r '.[]' <<<"$upcoming_numbers" | while read -r number; do
  echo "Cycle $number: $(count_of "$number") of $(jq -n --argjson capacity "$capacity" '$capacity * 10 | round / 10'), room for $(room_of "$number")"
done)"

if [ "$event" = "PostToolUse" ]; then
  # One line per future cycle with room, naming the cycle after it, or the Vault after the last, as its source.
  graduation="$(jq -r '. as $numbers | range(length) | "\($numbers[.]) \($numbers[. + 1] // "")"' <<<"$candidate_numbers" \
    | while read -r number source; do
      has_room "$number" || continue
      echo "Cycle $number has room for $(room_of "$number"): graduate issues into it from ${source:+cycle }${source:-the Vault}."
    done)"
  [ -z "$graduation" ] || graduation=$'\n'"Graduation: refill each upcoming cycle with room from the one after it, highest priority first, then oldest. The current cycle is never refilled. Priority stays as Josh set it."$'\n'"$graduation"

  jq -n --arg totals "$running_totals$graduation" '{
    hookSpecificOutput: {
      hookEventName: "PostToolUse",
      additionalContext: ("cycle-capacity: running totals of the upcoming cycles after this save, counting the issue just saved:\n" + $totals)
    }
  }'

  exit 0
fi

if [ "$is_spike" != "true" ]; then
  earlier_with_room="$(jq -r --argjson target "$target_number" '.[] | select(. < $target)' <<<"$candidate_numbers" | while read -r number; do
    has_room "$number" && { echo "$number"; break; }
  done)"

  if [ -n "$earlier_with_room" ]; then
    deny "Cycle $earlier_with_room has room ($(count_of "$earlier_with_room") issues against a capacity of $(printf '%.1f' "$capacity")); file it there."
  fi
fi

has_room "$target_number" && allow

target_count="$(count_of "$target_number")"
roll_forward="$(jq -r '.[]' <<<"$candidate_numbers" | while read -r number; do
  [ "$number" -gt "$target_number" ] && has_room "$number" && { echo "$number"; break; }
done)"

if [ -n "$roll_forward" ]; then
  advice="Cycle $roll_forward has room ($(count_of "$roll_forward") issues); file it there."
else
  advice="No later cycle has room; file it in the Vault with no cycle."
fi
deny "Cycle $target_number is full: $target_count issues against a capacity of $(printf '%.1f' "$capacity"). $advice"
