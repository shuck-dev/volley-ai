#!/usr/bin/env bash
# A plain cp of a skill's files onto their mirror is approved. Anything else gets no reply.
# shellcheck disable=SC2016
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/skill-mirror-approve.py"
passed=0
failed=0

home="$(realpath "$(mktemp -d)")"
trap 'rm -rf "$home"' EXIT
golden="$home/gamedev/volley-ai/skills"
bank="$home/.claude/projects/-home-josh-gamedev-volley/memory/skills"
mkdir -p "$golden/brew-tea/steps" "$golden/fold-map" "$golden/new-skill/steps" "$bank/brew-tea/steps" "$bank/fold-map"
touch "$golden/brew-tea/SKILL.md" "$golden/brew-tea/history.md" "$golden/brew-tea/steps/boil.md"
touch "$golden/brew-tea/steps/SKILL.md" "$golden/new-skill/SKILL.md"

check() {
  local label="$1" want="$2" got="$3"

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

run_hook() {
  jq -n --arg command "$1" '{tool_name: "Bash", tool_input: {command: $command}}' | HOME="$home" "$hook"
}

approval='{"hookSpecificOutput": {"hookEventName": "PermissionRequest", "decision": {"behavior": "allow"}}}'

expect_allow() {
  local output status

  output="$(run_hook "$2")"
  status=$?
  check "$1" "0:$approval" "$status:$output"
}

expect_silent() {
  local output status

  output="$(run_hook "$2")"
  status=$?
  check "$1" "0:" "$status:$output"
}

skill="$golden/brew-tea/SKILL.md"
history="$golden/brew-tea/history.md"
mirror="$bank/brew-tea"

expect_allow "hook approves cp of two files into matching skill folder" "cp $skill $history $mirror/"
expect_allow "hook approves cp into existing skill folder named without slash" "cp $skill $mirror"
expect_allow "hook approves cp onto same file" "cp $skill $mirror/SKILL.md"
expect_allow "hook approves cp onto same nested file" "cp $golden/brew-tea/steps/boil.md $mirror/steps/boil.md"
expect_allow "hook approves recursive cp of folder inside skill" "cp -r $golden/brew-tea/steps $mirror/"
expect_allow "hook approves cp with preserve and archive flags" "cp -p -a $skill $mirror/"

expect_allow "hook approves cp of nested file into matching folder" "cp $golden/brew-tea/steps/boil.md $mirror/steps/"

expect_silent "hook stays silent when nested file goes to skill folder" "cp $golden/brew-tea/steps/SKILL.md $mirror/"
expect_silent "hook stays silent when folder would nest inside its mirror" "cp -r $golden/brew-tea/steps $mirror/steps"
expect_silent "hook stays silent when destination folder is deeper than source" "cp $skill $mirror/sub/"
expect_silent "hook stays silent when source steps out of folder inside skill" "cp $golden/brew-tea/steps/../SKILL.md $mirror/"
expect_silent "hook stays silent when target flag follows source" "cp $skill -t $mirror/"
expect_silent "hook stays silent when new skill has no bank folder" "cp $golden/new-skill/SKILL.md $bank/new-skill"
expect_silent "hook stays silent when folder goes to missing bank folder" "cp -r $golden/new-skill/steps $bank/new-skill/"
expect_silent "hook stays silent when path is quoted" "cp \"$skill\" $mirror/"
expect_silent "hook stays silent when path starts with tilde" "cp ~/gamedev/volley-ai/skills/brew-tea/SKILL.md $mirror/"
expect_silent "hook stays silent when assignment comes first" "X=1 cp $skill $mirror/"
expect_silent "hook stays silent when flag makes hard link" "cp -l $skill $mirror/"
expect_silent "hook stays silent when flag makes symlink" "cp -s $skill $mirror/"
expect_silent "hook stays silent when flag keeps backup" "cp --backup $skill $mirror/"
expect_silent "hook stays silent when options end marker is given" "cp -- $skill $mirror/"

planning="$(jq -n --arg command "cp $skill $mirror/" '{tool_name: "Bash", permission_mode: "plan", tool_input: {command: $command}}' | HOME="$home" "$hook")"
check "hook stays silent when session is in plan mode" "" "$planning"

expect_silent "hook stays silent when second command follows" "cp $skill $mirror/ && rm $skill"
expect_silent "hook stays silent when commands are split by semicolon" "cp $skill $mirror/; ls"
expect_silent "hook stays silent when command has pipe" "cp $skill $mirror/ | cat"
expect_silent "hook stays silent when command has redirect" "cp $skill $mirror/ > $home/log"
expect_silent "hook stays silent when command has substitution" "cp $skill \$(echo $mirror)/"
expect_silent "hook stays silent when command has backticks" "cp $skill \`echo $mirror\`/"
expect_silent "hook stays silent when command has variable" "cp \$HOME/gamedev/volley-ai/skills/brew-tea/SKILL.md $mirror/"
expect_silent "hook stays silent when source has glob" "cp $golden/brew-tea/*.md $mirror/"
expect_silent "hook stays silent when source has brace expansion" "cp $golden/brew-tea/{SKILL,history}.md $mirror/"
expect_silent "hook stays silent when command has newline" "cp $skill $mirror/"$'\n'"ls"
expect_silent "hook stays silent when command ends with newline" "cp $skill $mirror/"$'\n'
expect_silent "hook stays silent when destination has parent step" "cp $skill $mirror/steps/../"
expect_silent "hook stays silent when skill names differ" "cp $skill $bank/fold-map/"
expect_silent "hook stays silent when one source is from another skill" "cp $skill $golden/fold-map/SKILL.md $mirror/"
expect_silent "hook stays silent when copy goes from bank to golden" "cp $mirror/SKILL.md $golden/brew-tea/"
expect_silent "hook stays silent when source is outside skills" "cp $home/notes.md $mirror/"
expect_silent "hook stays silent when destination is outside skills" "cp $skill $home/.claude/settings.json"
expect_silent "hook stays silent when destination is whole skills folder" "cp -r $golden/brew-tea/steps $bank/"
expect_silent "hook stays silent when source is whole skill folder" "cp -r $golden/brew-tea $mirror/"
expect_silent "hook stays silent when destination is another file" "cp $skill $mirror/history.md"
expect_silent "hook stays silent when two sources go to one file" "cp $skill $history $mirror/SKILL.md"
expect_silent "hook stays silent when paths are relative" "cp skills/brew-tea/SKILL.md $mirror/"
expect_silent "hook stays silent when flag is not allowed" "cp -f $skill $mirror/"
expect_silent "hook stays silent when flag follows source" "cp $skill --target-directory=$home $mirror/"
expect_silent "hook stays silent when command is not cp" "mv $skill $mirror/"
expect_silent "hook stays silent when cp has wrapper" "sudo cp $skill $mirror/"
expect_silent "hook stays silent when cp has no source" "cp $mirror/"

mkdir -p "$home/gamedev/volley-ai/agents/brew-tea" "${bank%/skills}/agents/brew-tea" "$golden/brew-tea/extras/cups"
expect_silent "hook stays silent when source is in folder beside skills" "cp $home/gamedev/volley-ai/agents/brew-tea/SKILL.md $mirror/"
expect_silent "hook stays silent when destination is in folder beside skills" "cp $skill ${bank%/skills}/agents/brew-tea/"
expect_silent "hook stays silent when nested folder goes to missing bank folder" "cp -r $golden/brew-tea/extras/cups $mirror/extras/"

not_bash="$(jq -n --arg command "cp $skill $mirror/" '{tool_name: "Monitor", tool_input: {command: $command}}' | HOME="$home" "$hook")"
check "hook stays silent when tool is not Bash" "" "$not_bash"

mkdir -p "$home/elsewhere" "$golden/link-out" "$bank/link-out" "$golden/fold-map/steps"
ln -s "$home/elsewhere" "$bank/sort-mail"
mkdir -p "$golden/sort-mail"
expect_silent "hook stays silent when skill folder in bank is symlink" "cp $golden/sort-mail/SKILL.md $bank/sort-mail/"
ln -s "$home/elsewhere/secret" "$golden/link-out/SKILL.md"
expect_silent "hook stays silent when source is symlink" "cp $golden/link-out/SKILL.md $bank/link-out/"
ln -s "$home/elsewhere/secret" "$golden/fold-map/steps/crease.md"
expect_silent "hook stays silent when source folder holds symlink" "cp -r $golden/fold-map/steps $bank/fold-map/"
ln -s "$home/elsewhere/secret" "$mirror/history.md"
expect_silent "hook stays silent when file in destination folder is symlink" "cp $history $mirror/"

garbage="$(printf 'not json' | HOME="$home" "$hook" 2>&1)"
check "hook stays silent when stdin is not JSON" "0:" "$?:$garbage"

wrong_shape="$(printf '{"tool_name": "Bash", "tool_input": "cp a b"}' | HOME="$home" "$hook" 2>&1)"
check "hook stays silent when tool_input is not an object" "0:" "$?:$wrong_shape"

echo "skill-mirror-approve: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
