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

expect allow "guard allows stdin dash when it follows flag that feeds heredoc" "$(bash_call "python3 -I - notes.md <<'EOF'
x = 1
EOF
git commit -m 'tidy the hook'")"
expect allow "guard allows stdin dash when it follows flag before commit" "$(bash_call "git diff | git apply -p1 - && git commit -m 'apply patch'")"
expect allow "guard allows stdin dash when it is body file" "$(bash_call "cat body | gh pr edit 12 --body-file -")"
expect allow "guard allows commit message when it has no dash" "$(bash_call "git commit -s -m 'art: crop the wall to its paint'")"
expect allow "guard allows commit message when words are hyphenated" "$(bash_call "git commit -m 'single-screen garden'")"
expect allow "guard allows markdown when it holds arrow" "$(write_call notes.md "load -> save")"
expect allow "guard allows code file when it holds spaced hyphen" "$(write_call tool.gd "var x = a - b")"
expect allow "guard allows gdshaderinc file when it subtracts" "$(write_call soul_mote_flight.gdshaderinc "float t = (now - flight[3].x) * rate;")"
expect allow "guard allows gdshader file when it subtracts" "$(write_call soul_mote.gdshader "float k = 1.0 - progress;")"
expect allow "guard allows shader file when extension is uppercase" "$(write_call SOUL.GDSHADERINC "float t = (now - start) * rate;")"
expect deny "guard denies markdown when prose uses hyphen as connector" "$(write_call notes.md "the soul flies - then lands")"
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
expect allow "guard allows markdown when spaced hyphen is inside inline code span" "$(write_call notes.md 'bans the pattern `word - word` in prose')"
expect allow "guard allows markdown when spaced hyphen is inside fenced block" "$(write_call notes.md $'Run it:\n```\nseq 1 10 | sort -n - \n```\nDone.')"
expect deny "guard denies markdown when em dash is inside inline code span" "$(write_call notes.md "see \`a ${em} b\`")"
# The single-quoted text is the literal input under test, so it must not expand.
# shellcheck disable=SC2016
expect deny "guard denies markdown when spaced hyphen is outside code span" "$(write_call notes.md 'run `ls` - then stop')"

expect allow "guard allows bullet inside blockquote" "$(write_call notes.md $'> - moved the wall\n> - painted the lawn')"
expect allow "guard allows bullet inside nested blockquote" "$(write_call notes.md '> > - moved the wall')"
expect allow "guard allows commit when earlier heredoc holds blockquoted bullet" "$(bash_call "python3 - <<'EOF'
text = \"> - moved the wall\\n> - painted the lawn\"
EOF
git commit -m 'tidy the notes'")"
expect deny "guard denies spaced hyphen inside blockquoted bullet" "$(write_call notes.md '> - the wall - it floats')"
expect deny "guard denies spaced hyphen after quote mark mid line" "$(write_call notes.md 'the wall > - it floats')"
expect deny "guard denies commit when escaped blockquoted bullet holds spaced hyphen" "$(bash_call "git commit -m '> - the wall - it floats'")"

dial_edit="python3 - <<'EOF'
from pathlib import Path
p = Path('scripts/feeder/feeder_dial.gd')
p.write_text(p.read_text().replace('old', 'return float(value - 1) / float(maxi(highest - 1, 1))'))
EOF"
expect allow "guard allows python heredoc when it edits gdscript arithmetic" "$(bash_call "$dial_edit")"
expect allow "guard allows commit when earlier python heredoc holds arithmetic" "$(bash_call "$dial_edit
git add scripts/feeder/feeder_dial.gd && git commit -s -m 'feat: scale the dial'")"
expect allow "guard allows commit when earlier heredoc writes arithmetic to code file" "$(bash_call "cat > tool.gd <<'EOF'
var span = maxi(items.size() - 1, 0)
EOF
git commit -m 'add the tool'")"
expect allow "guard allows pr create when earlier node heredoc holds arithmetic" "$(bash_call "node <<'EOF'
const n = Math.max(a.length - 1, 0)
EOF
gh pr create --title 'feat: count' --body 'adds the count'")"
expect deny "guard denies commit when earlier python heredoc holds em dash" "$(bash_call "python3 - <<'EOF'
x = 'a ${em} b'
EOF
git commit -m 'tidy'")"
expect deny "guard denies commit with spaced hyphen when it follows python heredoc" "$(bash_call "$dial_edit
git commit -m 'fix the bar - it was wrong'")"
expect deny "guard denies commit message heredoc when it holds spaced hyphen" "$(bash_call "git commit -s -m \"\$(cat <<'EOF'
fix: the bar - it was wrong
EOF
)\"")"
expect deny "guard denies heredoc written to markdown when it holds spaced hyphen" "$(bash_call "cat > notes.md <<'EOF'
the wall - it floats
EOF")"
expect deny "guard denies commit inside shell heredoc when it holds spaced hyphen" "$(bash_call "bash <<'EOF'
git commit -m 'fix the bar - it was wrong'
EOF")"
expect deny "guard denies double quoted commit message when it holds spaced hyphen" "$(bash_call 'git commit -m "fix the bar - it was wrong"')"
expect deny "guard denies pr body when it holds spaced hyphen" "$(bash_call 'gh pr create --title "feat: bar" --body "a - b"')"
expect deny "guard denies single quoted commit message when it holds spaced hyphen" "$(bash_call "git commit -m 'fix the wall - it floats'")"
expect deny "guard denies pr title when it holds spaced hyphen" "$(bash_call "gh pr create --title 'Garden - painted' --body x")"
expect deny "guard denies redirect into markdown when text holds spaced hyphen" "$(bash_call "printf 'a - b' > notes.md")"
expect deny "guard denies markdown write when it holds spaced hyphen" "$(write_call notes.md "the wall - it floats")"
expect deny "guard denies commit message when it holds em dash" "$(bash_call "git commit -m 'wall ${em} floats'")"

expect deny "guard denies interpreter heredoc when backslash precedes interpreter" "$(bash_call "a\\b python3 <<'EOF'
x = a - bb
EOF
git commit -m 'tidy'")"
expect allow "guard allows interpreter heredoc when semicolon precedes interpreter" "$(bash_call "true; python3 <<'EOF'
x = a - b
EOF
git commit -m 'tidy'")"

edit_call() {
  jq -n --arg path "$1" --arg text "$2" '{tool_name: "Edit", tool_input: {file_path: $path, new_string: $text}}'
}

page_script=$'<p>Hello</p>\n<script>\nconst w = width - margin.right\n</script>\n<p>Bye</p>'
expect allow "guard allows html write when script subtracts" "$(write_call page.html "$page_script")"
expect allow "guard allows html write when uppercase script tag has attributes" "$(write_call page.htm $'<SCRIPT type="module">\nconst w = a - b\n</SCRIPT>')"
expect allow "guard allows html write when style block subtracts" "$(write_call page.html $'<style>\n.a { width: calc(100% - 8px); }\n</style>')"
expect allow "guard allows html write when two scripts subtract around prose" "$(write_call page.html $'<script>x = a - b</script>\n<p>Middle</p>\n<script>y = c - d</script>')"
expect deny "guard denies html visible text when it holds spaced hyphen" "$(write_call page.html $'<p>the wall - it floats</p>')"
expect deny "guard denies html text between scripts when it holds spaced hyphen" "$(write_call page.html $'<script>x = a - b</script>\n<p>the wall - it floats</p>')"
expect deny "guard denies html script when it holds em dash" "$(write_call page.html $'<script>\nconst s = "a '"${em}"' b"\n</script>')"
expect deny "guard denies html visible text when it holds em dash" "$(write_call page.html "<p>the wall ${em} it floats</p>")"
expect deny "guard denies html text when it follows style-card element" "$(write_call page.html '<style-card>x</style-card><p>the wall - it floats</p>')"
expect deny "guard denies html text when it follows scripty element" "$(write_call page.html '<scripty>x</scripty><p>the wall - it floats</p>')"
expect allow "guard allows html script when prefix closer does not end it" "$(write_call page.html '<script>x</scriptx> a - b</script>')"
expect allow "guard allows html script when it is unclosed" "$(write_call page.html $'<p>Hi</p>\n<script>\nconst w = a - b')"
expect allow "guard allows html script when closer has space" "$(write_call page.html $'<script>x = a - b</script >')"
expect deny "guard denies html text when it follows spaced closer" "$(write_call page.html $'<script>x = a - b</script >\n<p>the wall - it floats</p>')"
expect allow "guard allows html script when path is uppercase" "$(write_call PAGE.HTML '<script>x = a - b</script>')"
expect deny "guard denies html visible text when path is uppercase" "$(write_call PAGE.HTML '<p>the wall - it floats</p>')"
expect allow "guard allows css calc when path is uppercase" "$(write_call STYLE.CSS '.a { width: calc(100% - 8px); }')"
expect deny "guard denies html edit when bare script fragment reads as prose" "$(edit_call page.html 'const w = width - margin.right')"
expect allow "guard allows html edit when it holds whole script block" "$(edit_call page.html '<script>const w = a - b</script>')"
expect allow "guard allows css file when calc subtracts" "$(write_call style.css '.a { width: calc(100% - 8px); }')"
expect deny "guard denies css file when it holds em dash" "$(write_call style.css "/* a ${em} b */")"

linear_call() {
  jq -n --arg tool "$1" --arg field "$2" --arg text "$3" '{tool_name: $tool, tool_input: {($field): $text}}'
}

for field in body description title content; do
  expect deny "guard denies Linear $field when it holds spaced hyphen" "$(linear_call mcp__linear__save_issue "$field" "the wall - it floats")"
  expect deny "guard denies Linear $field when it holds em dash" "$(linear_call mcp__linear__save_comment "$field" "the wall ${em} it floats")"
done
expect allow "guard allows Linear body when it has no dash" "$(linear_call mcp__linear__save_issue body "the wall floats")"
expect allow "guard allows Linear title when words are hyphenated" "$(linear_call mcp__linear__save_issue title "single-screen garden")"
expect deny "guard denies spaced hyphen when Linear tool is UpdateIssue" "$(linear_call mcp__linear__UpdateIssue description "the wall - it floats")"
expect allow "guard allows spaced hyphen when MCP tool is not Linear" "$(linear_call mcp__github__create_issue body "the wall - it floats")"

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

expect_open "guard returns empty object when JSON is malformed" '{not json'
expect_open "guard returns empty object when JSON is not object" '[]'
expect_open "guard returns empty object when content is not string" '{"tool_name": "Write", "tool_input": {"file_path": "a.md", "content": 7}}'
expect_open "guard returns empty object when command is not string" '{"tool_name": "Bash", "tool_input": {"command": ["git", "commit"]}}'

misfire="edit() { python3 - \"\$1\" <<'E'
to_home = _home - body.global_position
face(_home.x - body.global_position.x)
E
}
edit walker && git commit -s -m 'refactor: set the depth on a step'"
expect allow "guard allows gdscript heredoc when stdin dash precedes quoted argument" "$(bash_call "$misfire")"
expect deny "guard denies commit with spaced hyphen when it follows that heredoc" "$(bash_call "$misfire
git commit -s -m 'fix the dog - it floats'")"
expect allow "guard allows heredoc when stdin dash precedes word argument" "$(bash_call "python3 -I - walker <<'E'
x = 1
E
git commit -m 'tidy'")"
expect deny "guard denies prose when it precedes interpreter heredoc on one line" "$(bash_call "git commit -m 'drop node - slow' && node - a <<'E'
x = 1
E")"
expect deny "guard denies commit body when line starts with python" "$(bash_call "git commit -m 'fix: the bar

python - it was slow'")"
expect deny "guard denies commit body when line starts with godot" "$(bash_call "git commit -m 'fix: the bar

godot-scene - now parses'")"
expect deny "guard denies commit message when node follows parenthesis" "$(bash_call "git commit -m 'move it (node - not resource)'")"
expect deny "guard denies commit heredoc when line starts with node" "$(bash_call "git commit -F - <<'EOF'
fix: the bar

node - the rest follows.
EOF")"
expect deny "guard denies pr body table when cell starts with jq" "$(bash_call "gh pr create --title x --body '| tool | use |
| jq - filters |'")"
expect deny "guard denies pr body heredoc when line starts with deno" "$(bash_call "gh pr create --title x --body \"\$(cat <<'EOF'
deno - removed
EOF
)\"")"
expect deny "guard denies markdown heredoc when line starts with ruby" "$(bash_call "cat > notes.md <<'EOF'
ruby - the old language
EOF")"
expect deny "guard denies commit message when it names python mid line" "$(bash_call "git commit -m 'drop python - it was slow'")"

echo "em-dash hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
