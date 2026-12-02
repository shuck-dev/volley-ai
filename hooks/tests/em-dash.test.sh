#!/usr/bin/env bash
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/em-dash.sh"
passed=0
failed=0

expect() {
  local want="$1" label="$2" input="$3"
  local got=allow
  if printf '%s' "$input" | "$hook" | grep -q '"deny"'; then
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
expect allow "spaced hyphen inside an inline code span" "$(write_call notes.md 'bans the pattern `word - word` in prose')"
expect allow "spaced hyphen inside a fenced block" "$(write_call notes.md $'Run it:\n```\nseq 1 10 | sort -n - \n```\nDone.')"
expect deny "em dash inside an inline code span" "$(write_call notes.md "see \`a ${em} b\`")"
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

expect deny "spaced hyphen in a commit message" "$(bash_call "git commit -m 'fix the wall - it floats'")"
expect deny "spaced hyphen in a PR title" "$(bash_call "gh pr create --title 'Garden - painted' --body x")"
expect deny "spaced hyphen redirected into markdown" "$(bash_call "printf 'a - b' > notes.md")"
expect deny "spaced hyphen written to markdown" "$(write_call notes.md "the wall - it floats")"
expect deny "em dash in a commit message" "$(bash_call "git commit -m 'wall ${em} floats'")"

echo "em-dash hook: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
