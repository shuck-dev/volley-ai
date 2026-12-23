#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/em-dash.py"
passed=0
failed=0

expect() {
  local want="$1" label="$2" input="$3"
  local got=allow

  if grep -q '"deny"' < <(printf '%s' "$input" | "$hook"); then
    got=deny
  fi

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

bash_call() {
  jq -n --arg command "$1" '{tool_name: "Bash", tool_input: {command: $command}}'
}

write_call() {
  jq -n --arg path "$1" --arg content "$2" '{tool_name: "Write", tool_input: {file_path: $path, content: $content}}'
}

em=$'\xe2\x80\x94'

expect allow "stdin dash after a flag feeding a heredoc" "$(bash_call "python3 -I - notes.md <<'EOF'
x = 1
EOF
git commit -m 'tidy the hook'")"
expect allow "stdin dash after a flag before a commit" "$(bash_call "git diff | git apply -p1 - && git commit -m 'apply patch'")"
expect allow "stdin dash as a body file" "$(bash_call "cat body | gh pr edit 12 --body-file -")"
expect allow "clean commit message" "$(bash_call "git commit -s -m 'art: crop the wall to its paint'")"
expect allow "hyphenated words in a commit" "$(bash_call "git commit -m 'single-screen garden'")"
expect allow "arrow in markdown" "$(write_call notes.md "load -> save")"
expect allow "spaced hyphen in code" "$(write_call tool.gd "var x = a - b")"
expect allow "shader subtraction in a gdshaderinc" "$(write_call soul_mote_flight.gdshaderinc "float t = (now - flight[3].x) * rate;")"
expect allow "shader subtraction in a gdshader" "$(write_call soul_mote.gdshader "float k = 1.0 - progress;")"
expect allow "shader extension in capitals" "$(write_call SOUL.GDSHADERINC "float t = (now - start) * rate;")"
expect deny "prose connector in a markdown file" "$(write_call notes.md "the soul flies - then lands")"
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
expect allow "spaced hyphen inside an inline code span" "$(write_call notes.md 'bans the pattern `word - word` in prose')"
expect allow "spaced hyphen inside a fenced block" "$(write_call notes.md $'Run it:\n```\nseq 1 10 | sort -n - \n```\nDone.')"
expect deny "em dash inside an inline code span" "$(write_call notes.md "see \`a ${em} b\`")"
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
expect deny "spaced hyphen outside a code span" "$(write_call notes.md 'run `ls` - then stop')"

expect allow "bullet inside a blockquote" "$(write_call notes.md $'> - moved the wall\n> - painted the lawn')"
expect allow "bullet inside a nested blockquote" "$(write_call notes.md '> > - moved the wall')"
expect allow "blockquoted bullet in a heredoc before a commit" "$(bash_call "python3 - <<'EOF'
text = \"> - moved the wall\\n> - painted the lawn\"
EOF
git commit -m 'tidy the notes'")"
expect deny "spaced hyphen inside a blockquoted bullet" "$(write_call notes.md '> - the wall - it floats')"
expect deny "spaced hyphen after a quote mark mid-line" "$(write_call notes.md 'the wall > - it floats')"
expect deny "spaced hyphen in an escaped blockquoted bullet" "$(bash_call "git commit -m '> - the wall - it floats'")"

dial_edit="python3 - <<'EOF'
from pathlib import Path
p = Path('scripts/feeder/feeder_dial.gd')
p.write_text(p.read_text().replace('old', 'return float(value - 1) / float(maxi(highest - 1, 1))'))
EOF"
expect allow "arithmetic in a python heredoc editing gdscript" "$(bash_call "$dial_edit")"
expect allow "arithmetic in a python heredoc before a commit" "$(bash_call "$dial_edit
git add scripts/feeder/feeder_dial.gd && git commit -s -m 'feat: scale the dial'")"
expect allow "arithmetic in a heredoc written to a code file before a commit" "$(bash_call "cat > tool.gd <<'EOF'
var span = maxi(items.size() - 1, 0)
EOF
git commit -m 'add the tool'")"
expect allow "arithmetic in a node heredoc before a PR" "$(bash_call "node <<'EOF'
const n = Math.max(a.length - 1, 0)
EOF
gh pr create --title 'feat: count' --body 'adds the count'")"
expect deny "em dash in a python heredoc before a commit" "$(bash_call "python3 - <<'EOF'
x = 'a ${em} b'
EOF
git commit -m 'tidy'")"
expect deny "spaced hyphen in a commit after a python heredoc" "$(bash_call "$dial_edit
git commit -m 'fix the bar - it was wrong'")"
expect deny "spaced hyphen in a commit message heredoc" "$(bash_call "git commit -s -m \"\$(cat <<'EOF'
fix: the bar - it was wrong
EOF
)\"")"
expect deny "spaced hyphen in a heredoc written to markdown" "$(bash_call "cat > notes.md <<'EOF'
the wall - it floats
EOF")"
expect deny "spaced hyphen in a commit inside a shell heredoc" "$(bash_call "bash <<'EOF'
git commit -m 'fix the bar - it was wrong'
EOF")"
expect deny "spaced hyphen in a double-quoted commit message" "$(bash_call 'git commit -m "fix the bar - it was wrong"')"
expect deny "spaced hyphen in a PR body" "$(bash_call 'gh pr create --title "feat: bar" --body "a - b"')"
expect deny "spaced hyphen in a commit message" "$(bash_call "git commit -m 'fix the wall - it floats'")"
expect deny "spaced hyphen in a PR title" "$(bash_call "gh pr create --title 'Garden - painted' --body x")"
expect deny "spaced hyphen redirected into markdown" "$(bash_call "printf 'a - b' > notes.md")"
expect deny "spaced hyphen written to markdown" "$(write_call notes.md "the wall - it floats")"
expect deny "em dash in a commit message" "$(bash_call "git commit -m 'wall ${em} floats'")"

expect deny "backslash before an interpreter does not start a command segment" "$(bash_call "a\\b python3 <<'EOF'
x = a - bb
EOF
git commit -m 'tidy'")"
expect allow "semicolon before an interpreter starts a command segment" "$(bash_call "true; python3 <<'EOF'
x = a - b
EOF
git commit -m 'tidy'")"

edit_call() {
  jq -n --arg path "$1" --arg text "$2" '{tool_name: "Edit", tool_input: {file_path: $path, new_string: $text}}'
}

page_script=$'<p>Hello</p>\n<script>\nconst w = width - margin.right\n</script>\n<p>Bye</p>'
expect allow "subtraction inside an html script" "$(write_call page.html "$page_script")"
expect allow "subtraction inside an uppercase html script with attributes" "$(write_call page.htm $'<SCRIPT type="module">\nconst w = a - b\n</SCRIPT>')"
expect allow "subtraction inside an html style block" "$(write_call page.html $'<style>\n.a { width: calc(100% - 8px); }\n</style>')"
expect allow "subtraction in two html script blocks around prose" "$(write_call page.html $'<script>x = a - b</script>\n<p>Middle</p>\n<script>y = c - d</script>')"
expect deny "spaced hyphen in html visible text" "$(write_call page.html $'<p>the wall - it floats</p>')"
expect deny "spaced hyphen in html text between script blocks" "$(write_call page.html $'<script>x = a - b</script>\n<p>the wall - it floats</p>')"
expect deny "em dash inside an html script" "$(write_call page.html $'<script>\nconst s = "a '"${em}"' b"\n</script>')"
expect deny "em dash in html visible text" "$(write_call page.html "<p>the wall ${em} it floats</p>")"
expect deny "spaced hyphen after a look-alike custom element" "$(write_call page.html '<style-card>x</style-card><p>the wall - it floats</p>')"
expect deny "spaced hyphen after a script-prefixed element" "$(write_call page.html '<scripty>x</scripty><p>the wall - it floats</p>')"
expect allow "a prefix closer does not end a script" "$(write_call page.html '<script>x</scriptx> a - b</script>')"
expect allow "subtraction in an unclosed script strips to the end" "$(write_call page.html $'<p>Hi</p>\n<script>\nconst w = a - b')"
expect allow "subtraction in a script closed with a spaced closer" "$(write_call page.html $'<script>x = a - b</script >')"
expect deny "spaced hyphen after a spaced closer" "$(write_call page.html $'<script>x = a - b</script >\n<p>the wall - it floats</p>')"
expect allow "subtraction in an uppercase HTML path" "$(write_call PAGE.HTML '<script>x = a - b</script>')"
expect deny "spaced hyphen in an uppercase HTML path" "$(write_call PAGE.HTML '<p>the wall - it floats</p>')"
expect allow "calc subtraction in an uppercase CSS path" "$(write_call STYLE.CSS '.a { width: calc(100% - 8px); }')"
expect deny "bare script fragment in an html edit is prose" "$(edit_call page.html 'const w = width - margin.right')"
expect allow "script block inside an html edit" "$(edit_call page.html '<script>const w = a - b</script>')"
expect allow "calc subtraction in a css file" "$(write_call style.css '.a { width: calc(100% - 8px); }')"
expect deny "em dash in a css file" "$(write_call style.css "/* a ${em} b */")"

linear_call() {
  jq -n --arg tool "$1" --arg field "$2" --arg text "$3" '{tool_name: $tool, tool_input: {($field): $text}}'
}

for field in body description title content; do
  expect deny "spaced hyphen in a linear $field" "$(linear_call mcp__linear__save_issue "$field" "the wall - it floats")"
  expect deny "em dash in a linear $field" "$(linear_call mcp__linear__save_comment "$field" "the wall ${em} it floats")"
done
expect allow "clean linear body" "$(linear_call mcp__linear__save_issue body "the wall floats")"
expect allow "hyphenated words in a linear title" "$(linear_call mcp__linear__save_issue title "single-screen garden")"
expect deny "spaced hyphen in a linear tool outside save_" "$(linear_call mcp__linear__UpdateIssue description "the wall - it floats")"
expect allow "other mcp tool is not scanned" "$(linear_call mcp__github__create_issue body "the wall - it floats")"

expect_open() {
  local label="$1" input="$2"
  local got

  got="$(printf '%s' "$input" | "$hook" 2>/dev/null)"

  if [ "$got" = '{}' ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted {}, got $got"
  fi
}

expect_open "malformed json" '{not json'
expect_open "json that is not an object" '[]'
expect_open "non-string content" '{"tool_name": "Write", "tool_input": {"file_path": "a.md", "content": 7}}'
expect_open "non-string command" '{"tool_name": "Bash", "tool_input": {"command": ["git", "commit"]}}'

misfire="edit() { python3 - \"\$1\" <<'E'
to_home = _home - body.global_position
face(_home.x - body.global_position.x)
E
}
edit walker && git commit -s -m 'refactor: set the depth on a step'"
expect allow "stdin dash before a quoted argument, gdscript in the heredoc" "$(bash_call "$misfire")"
expect deny "spaced hyphen in a commit after that heredoc" "$(bash_call "$misfire
git commit -s -m 'fix the dog - it floats'")"
expect allow "stdin dash before a word argument" "$(bash_call "python3 -I - walker <<'E'
x = 1
E
git commit -m 'tidy'")"
expect deny "prose before an interpreter heredoc on one line" "$(bash_call "git commit -m 'drop node - slow' && node - a <<'E'
x = 1
E")"
expect deny "commit body line starting with an interpreter" "$(bash_call "git commit -m 'fix: the bar

python - it was slow'")"
expect deny "commit body line starting with godot" "$(bash_call "git commit -m 'fix: the bar

godot-scene - now parses'")"
expect deny "interpreter after a parenthesis in a commit" "$(bash_call "git commit -m 'move it (node - not resource)'")"
expect deny "interpreter line in a commit heredoc" "$(bash_call "git commit -F - <<'EOF'
fix: the bar

node - the rest follows.
EOF")"
expect deny "interpreter cell in a PR body table" "$(bash_call "gh pr create --title x --body '| tool | use |
| jq - filters |'")"
expect deny "interpreter line in a PR body heredoc" "$(bash_call "gh pr create --title x --body \"\$(cat <<'EOF'
deno - removed
EOF
)\"")"
expect deny "interpreter line in a markdown heredoc" "$(bash_call "cat > notes.md <<'EOF'
ruby - the old language
EOF")"
expect deny "interpreter named inside a commit message" "$(bash_call "git commit -m 'drop python - it was slow'")"

echo "em-dash hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
