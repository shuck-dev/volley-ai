#!/usr/bin/env bash
# The single-quoted texts are literal inputs under test, so they must not expand.
# shellcheck disable=SC2016
set -uo pipefail

hooks="$(cd "$(dirname "$0")/.." && pwd)"
# The wired entry is em-dash.py, and the OpenCode plugin runs prose-rules.py.
entries=("$hooks/em-dash.py" "$hooks/prose-rules.py")
work="$(mktemp -d)"
trap 'rm -r "$work"' EXIT
passed=0
failed=0

expect() {
  local want="$1" label="$2" input="$3"

  for entry in "${entries[@]}"; do
    local got=allow

    if grep -q '"deny"' <<<"$(printf '%s' "$input" | "$entry" 2>/dev/null)"; then
      got=deny
    fi

    if [ "$got" = "$want" ]; then
      passed=$((passed + 1))
    else
      failed=$((failed + 1))
      echo "FAIL ($label) ${entry##*/}: wanted $want, got $got"
    fi
  done
}

bash_call() {
  jq -n --arg command "$1" --arg cwd "$work" '{tool_name: "Bash", cwd: $cwd, tool_input: {command: $command}}'
}

# A PR body passed the way an agent usually writes one.
body_call() {
  bash_call "gh pr create --draft --title 'ci: tidy' --body \"\$(cat <<'EOF'
$1
EOF
)\""
}

create_issue() {
  jq -n --arg title "$1" --arg text "$2" '{tool_name: "mcp__linear__CreateIssue", tool_input: {title: $title, description: $text}}'
}

update_issue() {
  jq -n --arg type "$1" --arg value "$2" \
    '{tool_name: "mcp__linear__UpdateIssue", tool_input: {issue: {id: "x"}, description: [{type: $type, value: $value}]}}'
}

# The three rules.
for text in \
  'This works now!' \
  'It passes!!' \
  'Fixed (at last!) the dial.' \
  'It is worth noting the dial turns.' \
  'It is important to note the dial turns.' \
  'Moved it in order to reach it.' \
  'Moved it in
order to reach it.' \
  'Kept it for the purposes of testing.' \
  'Needless to say, it turns.' \
  'At the end of the day it turns.' \
  'This PR describes the dial.' \
  'This document covers the dial.' \
  'Read it. This doc explores the dial.' \
  '## Aim
This section explains the dial.' \
  '- This spike sets out the options.' \
  'Use `dial`!'; do
  expect deny "prose: $text" "$(body_call "$text")"
done

# Good sentences and everything the rules skip.
for text in \
  'Volley! runs on the web.' \
  'Renamed the VOLLEY! title card.' \
  'Marked the breaking change feat!: as the skill says.' \
  'Used feat! and fix(save)! for breaking changes.' \
  'The check keeps a != b and ![ -e file ] apart.' \
  'Run `git log !main` and `it works!`.' \
  '```
This PR describes it!
```' \
  '~~~text
in order to
~~~' \
  '- Item:

  ```
  Stop! in order to
  ```' \
  'Text.

    echo "in order to"; stop!' \
  '<!-- in order to! stop! -->' \
  '![The dial works!](https://example.com/works!.png)' \
  'See [the notes](docs/stop!.md).' \
  'See https://example.com/stop!/x for more.' \
  'Josh said "it works!" at the time.' \
  'Josh said “in order to” at the time.' \
  "Renamed the 'in order to' key." \
  'A 5" disc said "this works!" again.' \
  '> This PR describes it!
and stops it lazily!' \
  '<pre>stop!</pre>' \
  'The first file covers delivery; this doc covers painting.' \
  '> [!NOTE]
> Plain note.'; do
  expect allow "prose: $text" "$(body_call "$text")"
done

# Where a PR command keeps its title and body.
expect deny "title" "$(bash_call "gh pr create --title 'feat: it works!' --body ok")"
expect allow "breaking title" "$(bash_call "gh pr create --title 'feat!: drop the old save' --body ok")"
expect deny "short flags" "$(bash_call "gh pr create -t ok -b 'It works!'")"
expect deny "attached long flag" "$(bash_call "gh pr edit 3 --body='It works!'")"
expect deny "edit title" "$(bash_call "gh pr edit 3 --title 'fix: the dial works!'")"
expect deny "behind cd and a chain" "$(bash_call "cd /x && git push -u origin b && gh pr create -t ok -b 'It works!'")"
expect deny "inside bash -c" "$(bash_call "bash -c \"gh pr create -t ok -b 'It works!'\"")"
expect allow "quoted command is data" "$(bash_call "echo \"gh pr create -b 'It works!'\"")"
expect allow "another command" "$(bash_call "git commit -m 'It works!'")"
expect allow "label edit" "$(bash_call "gh pr edit 3 --add-label 'ready!'")"
expect allow "variable body" "$(bash_call 'gh pr create -t ok -b "$body"')"
expect allow "substituted body" "$(bash_call 'gh pr create -t ok -b "$(./make-body.sh)"')"
expect allow "heredoc fed to a script" "$(bash_call "gh pr create -t ok -b \"\$(python3 <<'EOF'
print('It works!')
EOF
)\"")"
expect allow "dependabot text below the line on edit" "$(bash_call "gh pr edit 3 --body 'Cleared the warnings.

---

Bumps a thing that works!'")"
expect deny "our text above the line on edit" "$(bash_call "gh pr edit 3 --body 'It works!

---

Bumps a thing.'")"
expect deny "below a line on create" "$(bash_call "gh pr create -t ok -b 'Intro.

---

It works!'")"

printf 'The dial works!\n' >"$work/bad.md"
printf 'The dial turns.\n' >"$work/good.md"
expect deny "body file" "$(bash_call "gh pr create -t ok --body-file $work/bad.md")"
expect deny "body file, short flag, relative" "$(bash_call "gh pr create -t ok -F bad.md")"
expect deny "body file after git" "$(bash_call "git push && gh pr edit 3 --body-file=$work/bad.md")"
expect allow "clean body file" "$(bash_call "gh pr create -t ok -F $work/good.md")"
expect allow "missing body file" "$(bash_call "gh pr create -t ok -F $work/none.md")"
expect allow "body from stdin" "$(bash_call "gh pr create -t ok -F -")"
expect allow "relative body file after cd" "$(bash_call "cd /x && gh pr create -t ok -F bad.md")"
expect allow "body file rewritten on the line" "$(bash_call "echo fine > $work/bad.md && gh pr create -t ok -F $work/bad.md")"
expect allow "body file after an unknown command" "$(bash_call "./write-body.sh && gh pr create -t ok -F $work/bad.md")"

# Linear issue saves.
expect deny "issue title" "$(create_issue 'Dial works!' 'ok')"
expect deny "issue description" "$(create_issue 'ok' 'It works!')"
expect allow "clean issue" "$(create_issue 'Dial turns' 'The dial turns.')"
expect deny "replace" "$(update_issue replace 'It works!')"
expect deny "added patch line" "$(update_issue patch '@@
 Old line.
+It works!')"
expect allow "removed and context patch lines" "$(update_issue patch '@@
 The dial works!
-It works!
+The dial turns.')"
expect allow "added line inside a fence" "$(update_issue patch '@@
 ```
+Stop! in order to
 ```')"
expect allow "added line before a closing fence" "$(update_issue patch '@@
 code
+stop! in order to
 ```')"
expect allow "comment tool is not read" "$(jq -n '{tool_name: "mcp__linear__PostComment", tool_input: {body: "It works!"}}')"

# The message quotes the hit and says what to write.
reason="$(create_issue ok 'Moved it in order to reach it.' | "$hooks/prose-rules.py")"

if grep -q 'Moved it in order to reach it' <<<"$reason" && grep -q 'Write \\"to\\"' <<<"$reason"; then
  passed=$((passed + 1))
else
  failed=$((failed + 1))
  echo "FAIL (message): $reason"
fi

for input in '{not json' '[]' '{"tool_name": "Bash", "tool_input": {"command": 7}}'; do
  expect allow "unreadable input: $input" "$input"
done

echo "prose rules: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
