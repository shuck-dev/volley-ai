#!/usr/bin/env bash
# Shared by the Linear issue hooks: which tools save an issue, a save's fields in one shape, and the API call.
# The connector names its tools save_issue (old), CreateIssue and UpdateIssue (new).
# A rename silently drops every hook keyed on a tool name, so each hook asks is_issue_save_tool instead of naming one.

# shellcheck disable=SC2034 # The variables are read by the scripts that source this file.
LINEAR_API_URL="${LINEAR_API_URL:-https://api.linear.app/graphql}"
UUID_PATTERN='^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'

is_issue_save_tool() {
  case "$1" in
    mcp__linear__save_issue | mcp__linear__CreateIssue | mcp__linear__UpdateIssue) return 0 ;;
    *) return 1 ;;
  esac
}

# Prints the fields the hooks read from a save's tool_input, whichever tool sent it.
# The team and project are a name, key or id string.
# save_issue sends a string, and CreateIssue sends {key} or {id} for the team and {id} for the project.
# The cycle is null, or {ref} for a number, name or id, or {type} for current, next or previous, or {date} for the cycle holding a date.
# The labels are a list of {name} or {id}, and save_issue sends bare names.
# shellcheck disable=SC2016 # jq variables are not shell expansions.
SAVE_FIELDS_FILTER='
  def reference: if type == "object" then (.key // .id // .name) else . end;
  def cycle_request:
    if type == "object" then
      if .type != null then {type}
      elif .id != null then {ref: .id}
      elif .date != null then {date}
      else empty end
    else {ref: tostring} end;
  def as_label: if type == "object" then . else {name: .} end;
  {
    id: (.id // ""),
    team: ((.team // "") | reference),
    project: ((.project // "") | reference),
    project_cleared: (has("project") and .project == null),
    cycle: ((.cycle // empty | cycle_request) // null),
    labels: [(.labels[]?, .addLabels[]?) | as_label],
    description: (.description // "")
  }'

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
