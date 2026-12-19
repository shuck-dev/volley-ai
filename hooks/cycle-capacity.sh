#!/usr/bin/env bash
# Denies an issue save (save_issue, CreateIssue or UpdateIssue) that files an issue into a future cycle already at or over capacity.
# It also denies a later future cycle while an earlier upcoming cycle still has room.
# The rule: trunk_dev_cycle/feedback_new_issues_skip_the_current_cycle.md.
#
# Capacity is the mean completed count of the last three cycles that completed any work.
# Linear exposes no capacity field, so it is computed from the GraphQL API.
# A cycle's issue count leaves out Duplicate, Canceled and Retired issues.
# A cycle has room when its count is below capacity, so 18 issues against 18.7 leaves room for one.
#
# A full future cycle still takes a swap: a higher-priority project in, a lower one or none out.
# A move out of that cycle in the last 60 minutes lets one issue in, read from Linear's IssueHistory.
# Moves in subtract from the moves out, so an issue moved out and back, or a second swap, earns nothing.
# Linear project priority is 1 Urgent to 4 Low, and 0 for none, which ranks below Low.
# When only the swap lookup fails, the full cycle is denied as before, with a note on stderr.
# A full cycle's deny names the incoming project's priority and up to 5 issues that could make way.
# The cycle is a number, name or id, or CreateIssue's {type: current|next}, {id} or {date}, resolved to one cycle of the team.
# The team is a key, name or id, and the project a name, key or id.
# A label sent by id is looked up by id to find a spike.
# Allowed without a check: no cycle argument, the current cycle, a cycle the issue is already in, and a past cycle.
# A same-cycle save that clears the issue's project is still checked against the no-project cap.
# The current cycle takes a started issue and a breaking bug.
# Each future cycle aims for about 70% project issues and 30% no-project issues.
# A no-project issue is denied a future cycle with room once that cycle holds its no-project cap of counted issues.
# The cap is 30% of capacity, rounded, so 6 at a capacity of 18.7.
# Project issues are not capped by it.
# An issue with no project, or whose project the save clears to null, is a no-project issue.
# For a no-project issue, the earlier-cycle check and the roll-forward advice skip a cycle at its no-project cap.
# A spike, labelled spike on the issue or in labels or addLabels, skips the earlier-cycle check.
# It looks one cycle further than the default, and that placement is left to judgement.
# An issue in the Open Source Release project takes no cycle at all, so that is denied.
# Every deny ends with a running total of each upcoming cycle, current through last, as "Cycle 20: 17 of 18.7, room for 2, no project 5 of 6".
# Room for N counts the issues that still fit while the count stays under capacity.
# The same script runs on PostToolUse and then reports those totals as additionalContext, counting the issue just saved.
# After the totals, it names each future cycle with room and the source that refills it: the next cycle, or the Vault after the last.
# That is graduation, trunk_dev_cycle/feedback_graduation_refills_upcoming_cycles.md, and the current cycle takes no part in it.
# Fails open, with a note on stderr, when the API cannot be read, so a Linear outage blocks no work.

# shellcheck disable=SC2016 # GraphQL and jq variables are not shell expansions.
set -uo pipefail

# shellcheck source=hooks/linear-issue.sh
source "$(dirname "${BASH_SOURCE[0]}")/linear-issue.sh"

CAPACITY_WINDOW=3
# Cycles 12 to 17 show 0 or 2 completed because their issues closed outside Linear's completed category.
MINIMUM_COMPLETED_COUNT=3
NO_CYCLE_PROJECT="Open Source Release"
EXCLUDED_STATE_NAMES='["Duplicate","Canceled","Retired"]'
SWAP_WINDOW_MINUTES=60
SWAP_ADVICE_LIMIT=5
NO_PROJECT_SHARE=0.3

ISSUE_QUERY='query($id: String!) { issue(id: $id) { team { key } cycle { number } project { name } labels { nodes { name } } } }'
CYCLES_QUERY='
  query($filter: TeamFilter!) {
    teams(filter: $filter) {
      nodes {
        key
        cycles(includeArchived: true, first: 50) {
          nodes { id number name startsAt endsAt isActive isFuture completedScopeHistory }
        }
      }
    }
  }'
ISSUES_QUERY='
    query($team: String!, $numbers: [Float!], $after: String) {
      issues(first: 250, after: $after, filter: {team: {key: {eq: $team}}, cycle: {number: {in: $numbers}}}) {
        pageInfo { hasNextPage endCursor }
        nodes { identifier title priority cycle { number } project { name priority } state { name type } }
      }
    }'
LABEL_NAMES_QUERY='query LabelNamesById($ids: [ID!]) { issueLabels(first: 50, filter: {id: {in: $ids}}) { nodes { name } } }'
PROJECT_QUERY='query ProjectByReference($filter: ProjectFilter!) { projects(first: 5, filter: $filter) { nodes { id name priority } } }'
RECENT_QUERY='
  query RecentIssueMoves($team: String!, $since: DateTimeOrDuration!) {
    issues(first: 100, filter: {team: {key: {eq: $team}}, updatedAt: {gt: $since}}) {
      pageInfo { hasNextPage }
      nodes {
        id identifier createdAt archivedAt state { name type } cycle { id } project { name priority }
        history(first: 50) { pageInfo { hasNextPage } nodes { createdAt fromCycleId toCycleId } }
      }
    }
  }'

# Linear ranks a project priority 1 Urgent to 4 Low, and 0 for none, which counts below Low.
PRIORITY_DEFS='
  def weight: if . == null or . == 0 then 5 else . end;
  def priority_label: {"1": "Urgent", "2": "High", "3": "Medium", "4": "Low"}[tostring] // "no";
'
COUNTED_DEF='def counted: (.state.type != "canceled") and ((.state.name | IN($excluded[])) | not);'
SWAP_DEFS="$PRIORITY_DEFS"'
  def can_make_way: .project == null or (.project.priority | weight) > $incoming_weight;
'

# Prints the swap credit for the target cycle: qualifying issues moved out, less every issue moved in.
# An issue counts as in the cycle at the window start when its first change in the window leaves it.
SWAP_BALANCE_FILTER="$SWAP_DEFS$COUNTED_DEF"'
  def left_for_good: (.state.type | IN("completed", "canceled")) or (.state.name | IN($excluded[])) or .archivedAt != null;
  def changes: [.history.nodes[] | select(.createdAt >= $since and (.fromCycleId != null or .toCycleId != null))] | sort_by(.createdAt);
  def was_in_target:
    if .createdAt >= $since then false
    elif (changes | length) == 0 then .cycle.id == $target
    else changes[0].fromCycleId == $target end;

  if .issues.pageInfo.hasNextPage then error("too many recently changed issues") else . end
  | if any(.issues.nodes[]; .history.pageInfo.hasNextPage and ((.history.nodes | last // {} | .createdAt // "") >= $since))
      then error("an issue history is longer than one page") else . end
  | [ .issues.nodes[]
      | select((.id == $self) or (((.identifier // "") | ascii_downcase) == $self) | not)
      | {issue: ., was: was_in_target, now: (.cycle.id == $target)} ]
  | ([ .[] | select(.was and (.now | not) and (.issue | left_for_good | not) and (.issue | can_make_way)) ] | length)
    - ([ .[] | select(.now and (.was | not) and (.issue | counted)) ] | length)'

# Lists the issues of the full cycle that a higher-priority project could swap out, worst first.
SWAP_CANDIDATES_FILTER="$SWAP_DEFS"'
  map(select((.state.type | IN("backlog", "unstarted", "triage")) and can_make_way))
  | sort_by([(.project != null), -(.project.priority | weight), -(.priority | weight)])
  | .[:$limit][]
  | "  \(.identifier) \"\(.title)\", " + (if .project == null then "no project" else "\(.project.name), \(.project.priority | priority_label) priority" end)'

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

is_issue_save_tool "$(jq -r '.tool_name // empty' <<<"$input")" || allow
event="$(jq -r '.hook_event_name // "PreToolUse"' <<<"$input")"
[ "$event" = "PreToolUse" ] || [ "$event" = "PostToolUse" ] || allow

fields="$(jq -c ".tool_input // {} | $SAVE_FIELDS_FILTER" <<<"$input")" || allow
requested_cycle="$(jq -c '.cycle // empty' <<<"$fields")"
[ -n "$requested_cycle" ] || allow

issue_id="$(jq -r '.id' <<<"$fields")"
team="$(jq -r '.team' <<<"$fields")"
project="$(jq -r '.project' <<<"$fields")"
project_cleared="$(jq -r '.project_cleared' <<<"$fields")"
current_cycle_number=""
existing_has_project=""
is_spike="$(jq -r '[.labels[].name // empty | ascii_downcase] | any(. == "spike")' <<<"$fields")"

if [ -n "$issue_id" ]; then
  [ -n "${LINEAR_API_KEY:-}" ] || fail_open "LINEAR_API_KEY is not set"
  issue_data="$(graphql "$ISSUE_QUERY" \
    "$(jq -n --arg id "$issue_id" '{id: $id}')")" || fail_open "could not read issue $issue_id"
  team="${team:-$(jq -r '.issue.team.key // empty' <<<"$issue_data")}"
  project="${project:-$(jq -r '.issue.project.name // empty' <<<"$issue_data")}"
  current_cycle_number="$(jq -r '.issue.cycle.number // empty' <<<"$issue_data")"
  existing_has_project="$(jq -r '.issue.project != null' <<<"$issue_data")"
  [ "$(jq -r '[.issue.labels.nodes[]?.name] | any(ascii_downcase == "spike")' <<<"$issue_data")" = "true" ] && is_spike=true
fi

# Resolves a project given as a name, id, slug or identifier and prints its id, name and priority.
project_by_reference() {
  local filter data

  filter="$(jq -n --arg reference "$1" '
    {or: ([{name: {eqIgnoreCase: $reference}},
           {slugId: {eq: ($reference | split("-") | last)}},
           {customIdentifier: {eqIgnoreCase: $reference}}]
          + (if $reference | test("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$") then [{id: {eq: $reference}}] else [] end))}
  ')" || return 1
  data="$(graphql "$PROJECT_QUERY" "$(jq -n --argjson filter "$filter" '{filter: $filter}')")" || return 1
  jq -ce '.projects.nodes | unique_by(.id) | if length == 1 then .[0] else error("no single project matches") end' <<<"$data"
}

incoming_project="$project"
[ "$project_cleared" != "true" ] || incoming_project=""

# CreateIssue names its project by id, so the id is resolved to a name before the no-cycle project is compared.
incoming_project_name="$incoming_project"

if [ "$event" = "PreToolUse" ] && [[ "$incoming_project" =~ $UUID_PATTERN ]] && [ -n "${LINEAR_API_KEY:-}" ]; then
  if project_info="$(project_by_reference "$incoming_project")"; then
    incoming_project_name="$(jq -r '.name' <<<"$project_info")"
  fi
fi

if [ "$event" = "PreToolUse" ] && [ "${incoming_project_name,,}" = "${NO_CYCLE_PROJECT,,}" ]; then
  deny "An issue in the $NO_CYCLE_PROJECT project takes no cycle for now. Save it with the cycle empty."
fi

[ -n "${LINEAR_API_KEY:-}" ] || fail_open "LINEAR_API_KEY is not set"
[ -n "$team" ] || fail_open "the save names no team and no issue to read one from"

team_filter="$(jq -n --arg team "$team" --arg uuid "$UUID_PATTERN" '
  {or: ([{key: {eqIgnoreCase: $team}}, {name: {eqIgnoreCase: $team}}]
        + (if $team | test($uuid) then [{id: {eq: $team}}] else [] end))}')"
cycles_data="$(graphql "$CYCLES_QUERY" "$(jq -n --argjson filter "$team_filter" '{filter: $filter}')")" || fail_open "could not read the cycles of team $team"

team_key="$(jq -r '.teams.nodes[0].key // empty' <<<"$cycles_data")"
[ -n "$team_key" ] || fail_open "no team matches $team"
cycles="$(jq -c '.teams.nodes[0].cycles.nodes' <<<"$cycles_data")"

# The requested cycle is a number, a name or an id, a type (current, next, previous) or a date.
target="$(jq -c --argjson request "$requested_cycle" '
  def on_date($date): (.startsAt // "")[:10] as $start | (.endsAt // "")[:10] as $end
    | $start != "" and $start <= $date[:10] and $date[:10] <= $end;
  if $request.type == "current" then map(select(.isActive))
  elif $request.type == "next" then map(select(.isFuture)) | sort_by(.number)
  elif $request.type == "previous" then map(select((.isFuture or .isActive) | not)) | sort_by(-.number)
  elif $request.date != null then map(select(on_date($request.date)))
  else map(select((.number | tostring) == $request.ref or .name == $request.ref or .id == $request.ref))
  end
  | first // empty
' <<<"$cycles")"
[ -n "$target" ] || fail_open "no cycle matches $requested_cycle"

target_number="$(jq -r '.number' <<<"$target")"

clearing_project_in_cycle=""

if [ "$event" = "PreToolUse" ]; then
  if [ "$target_number" = "$current_cycle_number" ] && [ "$project_cleared" = "true" ] && [ "$existing_has_project" = "true" ]; then
    clearing_project_in_cycle="true"
  elif [ "$target_number" = "$current_cycle_number" ]; then
    allow
  fi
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
no_project_cap="$(jq -n --argjson capacity "$capacity" --argjson share "$NO_PROJECT_SHARE" '$capacity * $share | round')"

candidate_numbers="$(jq -c '[ .[] | select(.isFuture) | .number ] | sort' <<<"$cycles")"
upcoming_numbers="$(jq -c '[ .[] | select(.isFuture or .isActive) | .number ] | sort' <<<"$cycles")"

# Issue count per candidate cycle, paged, with Duplicate, Canceled and Retired issues left out.
issue_counts='{}'
no_project_counts='{}'
target_issues='[]'
cursor='null'

while :; do
  page="$(graphql "$ISSUES_QUERY" "$(jq -n --arg team "$team_key" --argjson numbers "$upcoming_numbers" --argjson after "$cursor" \
      '{team: $team, numbers: $numbers, after: $after}')")" || fail_open "could not read the issues of the upcoming cycles"
  issue_counts="$(jq -c --argjson page "$page" --argjson excluded "$EXCLUDED_STATE_NAMES" "$COUNTED_DEF"'
    reduce ($page.issues.nodes[] | select(counted)) as $issue
      (.; .[$issue.cycle.number | tostring] += 1)
  ' <<<"$issue_counts")"
  no_project_counts="$(jq -c --argjson page "$page" --argjson excluded "$EXCLUDED_STATE_NAMES" "$COUNTED_DEF"'
    reduce ($page.issues.nodes[] | select(counted and .project == null)) as $issue
      (.; .[$issue.cycle.number | tostring] += 1)
  ' <<<"$no_project_counts")"
  target_issues="$(jq -c --argjson page "$page" --argjson excluded "$EXCLUDED_STATE_NAMES" --argjson target "$target_number" "$COUNTED_DEF"'
    . + [$page.issues.nodes[] | select(.cycle.number == $target and counted)]
  ' <<<"$target_issues")"
  [ "$(jq -r '.issues.pageInfo.hasNextPage' <<<"$page")" = "true" ] || break
  cursor="$(jq -c '.issues.pageInfo.endCursor' <<<"$page")"
done

count_of() { jq -r --arg number "$1" '.[$number] // 0' <<<"$issue_counts"; }
has_room() { jq -n --argjson count "$(count_of "$1")" --argjson capacity "$capacity" '$count < $capacity' | grep -q true; }
no_project_count_of() { jq -r --arg number "$1" '.[$number] // 0' <<<"$no_project_counts"; }
# A project issue fits any cycle with room.
# A no-project issue also needs the cycle under its no-project cap.
takes_issue() {
  has_room "$1" || return 1
  [ -n "$incoming_project" ] || [ "$(no_project_count_of "$1")" -lt "$no_project_cap" ]
}
room_of() { jq -n --argjson count "$(count_of "$1")" --argjson capacity "$capacity" '[($capacity | ceil) - $count, 0] | max'; }

# Prints where a denied issue goes instead: the first later cycle that takes it, or the Vault.
roll_forward_advice() {
  local roll_forward

  roll_forward="$(jq -r '.[]' <<<"$candidate_numbers" | while read -r number; do
    [ "$number" -gt "$target_number" ] && takes_issue "$number" && { echo "$number"; break; }
  done)"

  if [ -n "$roll_forward" ]; then
    echo "Cycle $roll_forward has room ($(count_of "$roll_forward") issues); file it there."
  else
    echo "No later cycle has room; file it in the Vault with no cycle."
  fi
}

no_project_cap_reason() {
  echo "Cycle $target_number has reached its no-project cap: $(no_project_count_of "$target_number") no-project issues against a cap of $no_project_cap, 30% of a capacity of $(printf '%.1f' "$capacity"). Each cycle aims for 70% project issues and 30% no-project issues. $(roll_forward_advice)"
}

# One line per upcoming cycle: its count against capacity and how many more issues fit under it.
running_totals="$(jq -r '.[]' <<<"$upcoming_numbers" | while read -r number; do
  echo "Cycle $number: $(count_of "$number") of $(jq -n --argjson capacity "$capacity" '$capacity * 10 | round / 10'), room for $(room_of "$number"), no project $(no_project_count_of "$number") of $no_project_cap"
done)"

if [ "$event" = "PostToolUse" ]; then
  # One line per future cycle with room, naming the cycle after it, or the Vault after the last, as its source.
  graduation="$(jq -r '. as $numbers | range(length) | "\($numbers[.]) \($numbers[. + 1] // "")"' <<<"$candidate_numbers" \
    | while read -r number source; do
      has_room "$number" || continue
      echo "Cycle $number has room for $(room_of "$number"): graduate issues into it from ${source:+cycle }${source:-the Vault}."
    done)"
  [ -z "$graduation" ] || graduation=$'\n'"Graduation: refill each upcoming cycle with room from the one after it, highest priority first, then oldest. A no-project issue graduates only while the cycle holds fewer than $no_project_cap no-project issues. The current cycle is never refilled. Priority stays as Josh set it."$'\n'"$graduation"

  jq -n --arg totals "$running_totals$graduation" '{
    hookSpecificOutput: {
      hookEventName: "PostToolUse",
      additionalContext: ("cycle-capacity: running totals of the upcoming cycles after this save, counting the issue just saved:\n" + $totals)
    }
  }'

  exit 0
fi

if [ "$clearing_project_in_cycle" = "true" ]; then
  [ "$(no_project_count_of "$target_number")" -lt "$no_project_cap" ] && allow
  deny "$(no_project_cap_reason)"
fi

# A label sent by id carries no name, so the ids are looked up for the spike label.
label_ids="$(jq -c '[.labels[] | .id // empty]' <<<"$fields")"

if [ "$is_spike" != "true" ] && [ "$label_ids" != "[]" ]; then
  label_data="$(graphql "$LABEL_NAMES_QUERY" "$(jq -n --argjson ids "$label_ids" '{ids: $ids}')")" || fail_open "could not read the labels $label_ids"
  is_spike="$(jq -r '[.issueLabels.nodes[].name | ascii_downcase] | any(. == "spike")' <<<"$label_data")"
fi

if [ "$is_spike" != "true" ]; then
  earlier_with_room="$(jq -r --argjson target "$target_number" '.[] | select(. < $target)' <<<"$candidate_numbers" | while read -r number; do
    takes_issue "$number" && { echo "$number"; break; }
  done)"

  if [ -n "$earlier_with_room" ]; then
    deny "Cycle $earlier_with_room has room ($(count_of "$earlier_with_room") issues against a capacity of $(printf '%.1f' "$capacity")); file it there."
  fi
fi

if has_room "$target_number"; then
  takes_issue "$target_number" && allow
  deny "$(no_project_cap_reason)"
fi

# Prints how many more issues moved into the target cycle recently than moved out to make way.
swap_balance() {
  local since data

  since="$(date -u -d "$SWAP_WINDOW_MINUTES minutes ago" +%Y-%m-%dT%H:%M:%S.000Z)" || return 1
  data="$(graphql "$RECENT_QUERY" "$(jq -n --arg team "$team_key" --arg since "$since" '{team: $team, since: $since}')")" || return 1
  jq -r --arg since "$since" --arg target "$(jq -r '.id' <<<"$target")" --arg self "${issue_id,,}" \
    --argjson incoming_weight "$incoming_weight" --argjson excluded "$EXCLUDED_STATE_NAMES" "$SWAP_BALANCE_FILTER" <<<"$data"
}

# Prints the swap guidance appended to the deny of a full cycle.
swap_advice() {
  local candidates=""

  [ -z "$incoming_weight" ] || candidates="$(jq -r --argjson incoming_weight "$incoming_weight" --argjson limit "$SWAP_ADVICE_LIMIT" \
    "$SWAP_CANDIDATES_FILTER" <<<"$target_issues")"

  if [ -z "$incoming_project" ]; then
    echo "A swap needs this issue in a project that outranks the one it replaces, and it has none."
  elif [ -z "$incoming_weight" ]; then
    return 0
  elif [ -z "$candidates" ]; then
    echo "No issue in cycle $target_number sits in a lower-priority project or none, so nothing can make way for this one."
  else
    echo "A swap can make room: this issue's project, $incoming_name, has $incoming_label priority."
    echo "Move one of these out of cycle $target_number, within $SWAP_WINDOW_MINUTES minutes, and each move out lets one issue in:"
    echo "$candidates"
  fi
}

incoming_weight=""

if [ -n "$incoming_project" ]; then
  if incoming_info="$(project_by_reference "$incoming_project")"; then
    incoming_name="$(jq -r '.name' <<<"$incoming_info")"
    incoming_label="$(jq -r "$PRIORITY_DEFS"'.priority | priority_label' <<<"$incoming_info")"
    incoming_weight="$(jq -r "$PRIORITY_DEFS"'.priority | weight' <<<"$incoming_info")"
  else
    echo "cycle-capacity: could not resolve the project $incoming_project; denying the full cycle without a swap" >&2
  fi
fi

if [ -n "$incoming_weight" ]; then
  if swap_credit="$(swap_balance)"; then
    [ "$swap_credit" -gt 0 ] && allow
  else
    echo "cycle-capacity: could not read the recent cycle moves; denying the full cycle without a swap" >&2
  fi
fi

target_count="$(count_of "$target_number")"
advice="$(roll_forward_advice)"
swap_guidance="$(swap_advice)"
deny "Cycle $target_number is full: $target_count issues against a capacity of $(printf '%.1f' "$capacity"). $advice${swap_guidance:+$'\n'$swap_guidance}"
