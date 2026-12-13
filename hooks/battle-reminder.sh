#!/usr/bin/env bash
# After a successful `gh pr create`, tells the dispatcher to battle the PR before the turn ends.
# Never blocks: any parse failure or unrelated command emits nothing.

set -uo pipefail

GH_LOOKUP_TIMEOUT_SECONDS=5

input="$(cat)"

quiet() { exit 0; }

[ "$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)" = "Bash" ] || quiet

command="$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)"

# Quoted strings and heredoc bodies are data, so blanking them stops a note that quotes the words looking like a create.
# Keep plugins/battle-reminder.js in step.
read -r -d '' blank_data <<'AWK'
function scan(line,   position, char, line_length, rest, strip, out) {
  out = ""; line_length = length(line); position = 1
  while (position <= line_length) {
    char = substr(line, position, 1)
    if (quote == "\047") { if (char == "\047") quote = ""; position++; continue }
    if (quote == "\"") { if (char == "\\") position += 2; else { if (char == "\"") quote = ""; position++ }; continue }
    if (char == "\\") { out = out char substr(line, position + 1, 1); position += 2; continue }
    if (char == "\047" || char == "\"") { quote = char; out = out "Q"; position++; continue }
    if (substr(line, position, 2) == "<<" && substr(line, position, 3) != "<<<") {
      rest = substr(line, position + 2); strip = 0
      if (substr(rest, 1, 1) == "-") { strip = 1; rest = substr(rest, 2) }
      sub(/^[ \t]+/, "", rest); sub(/^["\047\\]+/, "", rest)
      if (match(rest, /^[A-Za-z_][A-Za-z0-9_]*/)) { n_hd++; hd[n_hd] = substr(rest, 1, RLENGTH); hs[n_hd] = strip }
      out = out "<<"; position += 2; continue
    }
    out = out char; position++
  }
  return out
}
{
  if (in_body) {
    trimmed = $0
    if (hs[1]) sub(/^\t+/, "", trimmed)
    if (trimmed == hd[1]) {
      for (slot = 1; slot < n_hd; slot++) { hd[slot] = hd[slot + 1]; hs[slot] = hs[slot + 1] }
      n_hd--
      if (n_hd == 0) in_body = 0
    }
    print ""
    next
  }
  print scan($0)
  if (n_hd > 0 && quote == "") in_body = 1
}
AWK

executable="$(awk "$blank_data" <<<"$command" 2>/dev/null)"

# gh must sit where a command starts, so `echo "gh pr create"` or `grep` for it stays quiet.
[[ "$executable" =~ (^|[\;\&\|\(]|$'\n')[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*gh[[:space:]]+pr[[:space:]]+create([[:space:]]|$) ]] || quiet

failed="$(jq -r '(.tool_response | objects | (.is_error == true or ((.exit_code // .exitCode // 0) != 0))) // false' <<<"$input" 2>/dev/null)"
[ "$failed" = "true" ] && quiet

number="$(jq -r '.tool_response | tojson' <<<"$input" 2>/dev/null \
  | grep -oE 'github\.com/[^/"[:space:]]+/[^/"[:space:]]+/pull/[0-9]+' | tail -1 | grep -oE '[0-9]+$')"

if [ -z "$number" ]; then
  working_directory="$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)"
  head=""
  repo=""

  # Only the create's own --head/-H names a branch, because the payload cwd is the session's, not where the command ran.
  if [[ "$command" =~ (--head|-H)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    head="${BASH_REMATCH[2]#*:}"
  fi

  if [[ "$command" =~ (--repo|-R)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    repo="${BASH_REMATCH[2]}"
  fi

  if [ -n "$head" ] && [ -n "$working_directory" ] && [ -d "$working_directory" ]; then
    number="$(cd "$working_directory" && timeout "$GH_LOOKUP_TIMEOUT_SECONDS" gh pr list ${repo:+-R "$repo"} --head "$head" --state open --json number -q '.[0].number' 2>/dev/null)"
  fi
fi

if [[ "$number" =~ ^[0-9]+$ ]]; then
  subject="PR #$number"
else
  subject="the PR just opened"
fi

jq -n --arg subject "$subject" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: ("battle-reminder: " + $subject + " was just opened. Load the battle skill and battle it now, before ending the turn. A main PR gets its path-matched reviewers; an off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer, the best path-matched one, code-quality when nothing narrower fits.")
  }
}'
