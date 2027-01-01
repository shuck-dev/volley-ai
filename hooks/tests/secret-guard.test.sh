#!/usr/bin/env bash
# HOME is a scratch folder, so no case names a real key file.
# shellcheck disable=SC2016,SC2088
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/secret-guard.py"
passed=0
failed=0

HOME="$(mktemp -d)"
export HOME
trap 'rm -r "$HOME"' EXIT

mkdir -p "$HOME/.claude" "$HOME/.config/freesound"
touch "$HOME/.claude/settings.json" "$HOME/.claude.json" "$HOME/.config/freesound/credentials"
ln -s "$HOME/.claude.json" "$HOME/zz-link.json"

mark="[key ""hidden]"

# The arguments are the wanted answer, the label, the tool and its input as JSON.
expect() {
  local want="$1" label="$2" tool="$3" input="$4"
  local got=allow output

  output="$(jq -cn --arg tool "$tool" --argjson input "$input" --arg cwd "$HOME" '{tool_name: $tool, tool_input: $input, cwd: $cwd}' | "$hook")"

  if grep -q '"deny"' <<<"$output"; then
    got=deny
  fi

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted $want, got $got"
  fi
}

bash_case() {
  expect "$1" "$2" Bash "$(jq -cn --arg command "$3" '{command: $command}')"
}

bash_case deny "guard denies cat of settings" 'cat ~/.claude/settings.json'
bash_case deny "guard denies cat when path uses HOME" 'cat "$HOME/.claude.json"'
bash_case deny "guard denies cat when path is relative after cd" 'cd ~/.claude && cat settings.json'
bash_case deny "guard denies cat when glob matches key file" 'cat ~/.claude/*.json'
bash_case deny "guard denies cat through symlink" 'cat zz-link.json'
bash_case deny "guard denies cat when second file" 'cat README.md ~/.config/freesound/credentials'
bash_case deny "guard denies cat of OpenCode config" 'cat ~/.config/opencode/opencode.json'
bash_case deny "guard denies cat fed by input redirect" 'cat < ~/.claude.json'
bash_case deny "guard denies cat when piped into pager" 'cat ~/.claude.json | less'
bash_case deny "guard denies cat inside bash -c" "bash -c 'cat ~/.claude.json'"
bash_case deny "guard denies cat inside substitution" 'echo "$(cat ~/.claude.json)"'
bash_case deny "guard denies jq identity filter" 'jq . ~/.claude.json'
bash_case deny "guard denies jq identity filter with flags" "jq -r '.' ~/.claude/settings.json"
bash_case deny "guard denies jq fed by input redirect" 'jq . < ~/.claude.json'
bash_case deny "guard denies python json.tool" 'python3 -m json.tool ~/.claude.json'
bash_case deny "guard denies grep when pattern matches every line" "grep -n '' ~/.claude.json"
bash_case deny "guard denies recursive match-everything search of key folder" 'rg . ~/.claude'
bash_case deny "guard denies sed printing all lines" "sed -n '1,\$p' ~/.claude.json"
bash_case deny "guard denies sed substitution printing all lines" "sed 's/a/b/' ~/.claude.json"
bash_case deny "guard denies awk printing all lines" "awk '{print}' ~/.claude.json"
bash_case deny "guard denies head with 100000 lines" 'head -n 100000 ~/.claude.json'
bash_case deny "guard denies tail from first line" 'tail -n +1 ~/.claude.json'
bash_case deny "guard denies base64" 'base64 ~/.config/freesound/credentials'
bash_case deny "guard denies env" 'env'
bash_case deny "guard denies env when sorted" 'env | sort'
bash_case deny "guard denies env with only assignments" 'env FOO=1'
bash_case deny "guard denies printenv" 'printenv'
bash_case deny "guard denies bare set" 'cd /tmp && set'
bash_case deny "guard denies export listing" 'export -p'

bash_case allow "guard allows jq on one path" "jq '.model' ~/.claude/settings.json"
bash_case allow "guard allows jq on one path with argument" "jq --arg n x '.mcp[\$n]' ~/.claude.json"
bash_case allow "guard allows grep for one name" 'grep -n model ~/.claude/settings.json'
bash_case allow "guard allows grep count of every line" "grep -c '' ~/.claude.json"
bash_case allow "guard allows head" 'head -n 5 ~/.claude.json'
bash_case allow "guard allows tail" 'tail -20 ~/.claude.json'
bash_case allow "guard allows sed line range" "sed -n '1,20p' ~/.claude.json"
bash_case allow "guard allows sed in place" "sed -i 's/a/b/' ~/.claude.json"
bash_case allow "guard allows cat piped into grep" 'cat ~/.claude.json | grep model'
bash_case allow "guard allows cat captured in variable" 'TOKEN="$(cat ~/.config/freesound/credentials)"'
bash_case allow "guard allows cat captured after another command" 'cd /tmp && k=$(cat ~/.claude.json)'
bash_case deny "guard denies echoed cat behind equals sign in quotes" 'echo "k=$(cat ~/.claude.json)"'
bash_case allow "guard allows cat redirected to file" 'cat ~/.claude.json > zz-copy.json'
bash_case allow "guard allows sourcing credentials" '( . ~/.config/freesound/credentials; curl -s url )'
bash_case allow "guard allows write into settings" "echo '{}' > ~/.claude/settings.json"
bash_case allow "guard allows copy of settings" 'cp ~/.claude/settings.json zz-backup.json'
bash_case allow "guard allows cat of other file" 'cat README.md'
bash_case allow "guard allows cat of project settings" 'cat project/.claude/settings.json'
bash_case allow "guard allows key path in commit message" 'git commit -m "docs: cat ~/.claude.json is refused"'
bash_case allow "guard allows env running command" 'env FOO=1 make'
bash_case allow "guard allows env piped into grep" 'env | grep ^PATH'
bash_case allow "guard allows printenv of one name" 'printenv HOME'
bash_case allow "guard allows set with flags" 'set -euo pipefail'
bash_case allow "guard allows export of one name" 'export FOO=1'
bash_case allow "guard allows unreadable eval" 'eval "$x"'

bash_case deny "guard denies jq printing API key field" "jq -r '.mcp.sound.apiKey' ~/.claude.json"
bash_case deny "guard denies jq printing env block" "jq '.env' ~/.claude/settings.json"
bash_case deny "guard denies jq printing headers" "jq -r '.mcpServers.x.headers' ~/.claude.json"
bash_case deny "guard denies jq printing Authorization" "jq -r '.x.Authorization' ~/.config/opencode/opencode.json"
bash_case deny "guard denies jq printing bracketed token field" "jq -r '.[\"access_token\"]' ~/.claude.json"
bash_case deny "guard denies grep for Freesound key" 'grep FREESOUND_API_KEY ~/.config/freesound/credentials'
bash_case deny "guard denies secret field cut by later stage" "jq -r .env.API_KEY ~/.claude.json | cut -d_ -f2"
bash_case deny "guard denies secret field from cat piped into jq" "cat ~/.claude.json | jq -r .primaryApiKey"
bash_case deny "guard denies secret field echoed from substitution" 'echo "$(jq -r .apiKey ~/.claude.json)"'
bash_case deny "guard denies echo of key after sourcing credentials" '. ~/.config/freesound/credentials && echo "$FREESOUND_API_KEY"'
bash_case deny "guard denies printenv of key after sourcing credentials" '( source ~/.config/freesound/credentials; printenv FREESOUND_API_KEY )'

bash_case allow "guard allows secret field captured in variable" 'VALUE="$(jq -r .env.API_KEY ~/.claude.json)"; curl -H "X: $VALUE" url'
bash_case allow "guard allows secret field substituted into curl" 'curl -H "X: $(jq -r .apiKey ~/.claude.json)" url'
bash_case allow "guard allows secret field piped into another command" 'jq -r .apiKey ~/.claude.json | gh secret set NAME'
bash_case allow "guard allows write of secret field" "jq '.env.API_KEY = \"x\"' ~/.claude.json > zz-new.json"
bash_case allow "guard allows sed in place of secret field" "sed -i 's/API_KEY=.*/API_KEY=x/' ~/.config/freesound/credentials"
bash_case allow "guard allows jq listing env names" "jq '.env | keys' ~/.claude/settings.json"
bash_case allow "guard allows jq deleting env block" "jq 'del(.env) | .model' ~/.claude/settings.json"
bash_case allow "guard allows grep count of key lines" 'grep -c API_KEY ~/.config/freesound/credentials'
bash_case allow "guard allows grep for client ID" 'grep CLIENT_ID ~/.config/freesound/credentials'
bash_case allow "guard allows key field of other file" 'jq .apiKey package.json'
bash_case allow "guard allows echo of other variable after sourcing credentials" '. ~/.config/freesound/credentials && echo "$HOME"'

bash_case allow "guard allows grep for hyphenated hook name" 'grep secret-filter ~/.claude/settings.json'
bash_case deny "guard denies grep for hyphenated name ending in key" 'grep x-api-key ~/.claude.json'
bash_case allow "guard allows jq listing entry names" "jq -r '.mcpServers | to_entries[] | .key' ~/.claude.json"
bash_case allow "guard allows jq listing entry names beside one value field" "jq '.mcpServers | to_entries[] | {name: .key, type: .value.type}' ~/.claude.json"
bash_case deny "guard denies jq printing key field of entry value" "jq -r '.mcpServers | to_entries[] | .value.key' ~/.claude.json"
bash_case deny "guard denies jq printing whole entry value picked by name" "jq -r '.x | to_entries[] | select(.key | test(\"a\")) | .value' ~/.claude.json"
bash_case deny "guard denies jq printing key field without entries" "jq -r '.mcpServers[] | .key' ~/.claude.json"

bash_case allow "guard allows jq listing env entry names" "jq '.env|to_entries[]|.key' ~/.claude/settings.json"
bash_case deny "guard denies jq printing env entries" "jq '.env|to_entries[]' ~/.claude/settings.json"
bash_case deny "guard denies jq printing env entry values" "jq '.env|to_entries[]|.value' ~/.claude/settings.json"

bash_case allow "guard allows substitution into curl beside echo" 'curl -H "X: $(jq -r .apiKey ~/.claude.json)" url; echo done'
bash_case allow "guard allows substitution into curl inside echoed substitution" 'echo "$(curl -H "X: $(jq -r .apiKey ~/.claude.json)" url)"'
bash_case deny "guard denies echoed secret field beside curl" 'curl url; echo "k=$(jq -r .apiKey ~/.claude.json)"'
bash_case deny "guard denies echoed secret field inside bash -c" "bash -c 'echo \$(jq -r .apiKey ~/.claude.json)'"

sourced='. ~/.config/freesound/credentials && echo '
bash_case deny "guard denies echo of braced key in quotes" "$sourced"'"${FREESOUND_API_KEY}"'
bash_case deny "guard denies echo of braced key without quotes" "$sourced"'${FREESOUND_API_KEY}'
bash_case deny "guard denies echo of braced key with default" "$sourced"'"${FREESOUND_API_KEY:-none}"'
bash_case deny "guard denies echo of braced key before more text" "$sourced"'"${FREESOUND_API_KEY}_x"'
bash_case allow "guard allows echo that only says braced key is set" "$sourced"'"${FREESOUND_API_KEY:+set}"'
bash_case allow "guard allows echo of braced key length" "$sourced"'"${#FREESOUND_API_KEY}"'
bash_case allow "guard allows echo of braced other variable" "$sourced"'"${HOME}"'

bash_case allow "guard allows jq printing one harmless env field" "jq -r '.env.MODEL' ~/.claude/settings.json"
bash_case allow "guard allows jq printing one bracketed harmless env field" "jq '.env[\"MODEL\"]' ~/.claude/settings.json"
bash_case deny "guard denies jq printing env field named token" "jq -r '.env.AUTH_TOKEN' ~/.claude/settings.json"
bash_case deny "guard denies jq printing env field named PAT" "jq -r '.env.GITHUB_PAT' ~/.claude/settings.json"
bash_case deny "guard denies jq printing every env value" "jq '.env[]' ~/.claude/settings.json"
bash_case deny "guard denies jq printing env block after one field" "jq '.env.MODEL, .env' ~/.claude/settings.json"

bash_case deny "guard denies marker redirected into file" "echo 'k=$mark' > config.ini"
bash_case deny "guard denies marker in heredoc written to file" "cat > f <<'EOF'"$'\n'"$mark"$'\n'"EOF"
bash_case deny "guard denies marker in sed in place" "sed -i 's/x/$mark/' f"
bash_case deny "guard denies marker piped into tee" "echo '$mark' | tee f"
bash_case deny "guard denies marker in inline Python" "python3 -c 'open(\"f\",\"w\").write(\"$mark\")'"
bash_case allow "guard allows grep for marker" "grep -rn '$mark' logs 2>/dev/null"
bash_case allow "guard allows marker in commit message" "git commit -m 'fix: $mark'"

read_case() {
  expect "$1" "$2" Read "$(jq -cn --arg path "$HOME/$3" --argjson extra "$4" '{file_path: $path} + $extra')"
}

read_case deny "guard denies whole Read" .claude/settings.json '{}'
read_case deny "guard denies Read with limit of 100000 lines" .claude.json '{"limit": 100000}'
read_case deny "guard denies Read from first line with no limit" .claude.json '{"offset": 1}'
read_case allow "guard allows Read with offset and limit" .claude.json '{"offset": 1, "limit": 20}'
read_case allow "guard allows Read from later line" .claude.json '{"offset": 40}'
read_case allow "guard allows whole Read of other file" README.md '{}'

file="$(jq -cn --arg mark "$mark" --arg path "$HOME/zz-doc" '{file_path: $path, content: $mark}')"
expect deny "guard denies Write that adds marker" Write "$file"
printf '%s\n' "$mark" >"$HOME/zz-doc"
expect allow "guard allows Write that keeps marker already in file" Write "$file"

edit="$(jq -cn --arg mark "$mark" '{file_path: "/x", old_string: "a", new_string: $mark}')"
expect deny "guard denies Edit that adds marker" Edit "$edit"
edit="$(jq -cn --arg mark "$mark" '{file_path: "/x", old_string: $mark, new_string: ($mark + " b")}')"
expect allow "guard allows Edit that keeps marker" Edit "$edit"
expect allow "guard allows ordinary Edit of settings" Edit "$(jq -cn --arg path "$HOME/.claude/settings.json" '{file_path: $path, old_string: "a", new_string: "b"}')"

garbage="$(printf 'not json' | "$hook")"

if [ -z "$garbage" ]; then passed=$((passed + 1)); else failed=$((failed + 1)); echo "FAIL (guard stays silent when stdin is not JSON): got $garbage"; fi

echo "secret-guard: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
