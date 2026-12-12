#!/usr/bin/env bash
# After a successful `gh pr create`, tells the dispatcher to battle the PR before the turn ends.
# Never blocks: any parse failure or unrelated command emits nothing.

set -uo pipefail

input="$(cat)"

quiet() { exit 0; }

[ "$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null)" = "Bash" ] || quiet

command="$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)"

# Quoted strings and heredoc bodies are data, not commands: blank them so a test file or note that
# merely contains the words cannot look like a create. Keep plugins/battle-reminder.js in step.
read -r -d '' blank_data <<'AWK'
function scan(line,   i, c, n, rest, strip, out) {
  out = ""; n = length(line); i = 1
  while (i <= n) {
    c = substr(line, i, 1)
    if (q == "\047") { if (c == "\047") q = ""; i++; continue }
    if (q == "\"") { if (c == "\\") i += 2; else { if (c == "\"") q = ""; i++ }; continue }
    if (c == "\\") { out = out c substr(line, i + 1, 1); i += 2; continue }
    if (c == "\047" || c == "\"") { q = c; out = out "Q"; i++; continue }
    if (substr(line, i, 2) == "<<" && substr(line, i, 3) != "<<<") {
      rest = substr(line, i + 2); strip = 0
      if (substr(rest, 1, 1) == "-") { strip = 1; rest = substr(rest, 2) }
      sub(/^[ \t]+/, "", rest); sub(/^["\047\\]+/, "", rest)
      if (match(rest, /^[A-Za-z_][A-Za-z0-9_]*/)) { n_hd++; hd[n_hd] = substr(rest, 1, RLENGTH); hs[n_hd] = strip }
      out = out "<<"; i += 2; continue
    }
    out = out c; i++
  }
  return out
}
{
  if (in_body) {
    t = $0
    if (hs[1]) sub(/^\t+/, "", t)
    if (t == hd[1]) {
      for (k = 1; k < n_hd; k++) { hd[k] = hd[k + 1]; hs[k] = hs[k + 1] }
      n_hd--
      if (n_hd == 0) in_body = 0
    }
    print ""
    next
  }
  print scan($0)
  if (n_hd > 0 && q == "") in_body = 1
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
  cwd="$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)"
  head=""
  repo=""

  # Only the create's own --head/-H names a branch; the payload cwd is the session's, not where the command ran.
  if [[ "$command" =~ (--head|-H)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    head="${BASH_REMATCH[2]#*:}"
  fi

  if [[ "$command" =~ (--repo|-R)[[:space:]=]+[\"\']?([^[:space:]\"\']+) ]]; then
    repo="${BASH_REMATCH[2]}"
  fi

  if [ -n "$head" ] && [ -n "$cwd" ] && [ -d "$cwd" ]; then
    number="$(cd "$cwd" && timeout 5 gh pr list ${repo:+-R "$repo"} --head "$head" --state open --json number -q '.[0].number' 2>/dev/null)"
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
