#!/usr/bin/env bash
# Every key here is made up and built at run time, so no key-shaped string sits in the repo.
# shellcheck disable=SC2016
set -uo pipefail

hook="$(cd "$(dirname "$0")/.." && pwd)/secret-filter.py"
passed=0
failed=0

mark="[key ""hidden]"
body="$(printf 'Qz7w%.0s' {1..10})"
hex="$(printf '3f9a%.0s' {1..10})"
uuid="3f9a1c2b-77de-4a10-9c3e-5b8d2f6a4e91"

check() {
  local label="$1" got="$2" want="$3"

  if [ "$got" = "$want" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): wanted '$want', got '$got'"
  fi
}

# run <tool_response json>: the hook's stdout.
run() {
  jq -cn --argjson response "$1" '{hook_event_name: "PostToolUse", tool_name: "Bash", tool_response: $response}' | "$hook"
}

# shown <text>: what Claude reads of a Bash stdout holding the text.
shown() {
  local output

  output="$(run "$(jq -cn --arg text "$1" '{stdout: $text}')")"

  if [ -z "$output" ]; then
    printf '%s' "$1"

    return
  fi

  jq -r '.hookSpecificOutput.updatedToolOutput.stdout' <<<"$output"
}

hides() {
  check "filter hides $1" "$(shown "$2")" "$3"
}

keeps() {
  check "filter keeps $1" "$(run "$(jq -cn --arg text "$2" '{stdout: $text}')")" ""
}

hides "Linear API key" "a lin_api_$body b" "a $mark b"
hides "Linear OAuth token" "lin_oauth_$hex" "$mark"
hides "Context7 key" "ctx7sk-$uuid" "$mark"
hides "GitHub classic token" "x=ghp_$body" "x=$mark"
hides "GitHub app token with dots" "ghs_$body.$body-$body end" "$mark end"
hides "GitHub fine-grained token" "github_pat_$body" "$mark"
hides "Anthropic key" "sk-ant-api03-$body" "$mark"
hides "OpenAI key" "sk-proj-$body" "$mark"
hides "AWS access key ID" "id AKIA$(printf 'Q7%.0s' {1..8})" "id $mark"
hides "Slack token" "xoxb-""1234567890-$body" "$mark"
slashed="$(printf 'wJalrX/K7mD/%.0s' {1..3})"
hides "AWS secret in ini form" "aws_secret_access_key = $slashed" "aws_secret_access_key = $mark"
hides "shell export" "export FREESOUND_API_KEY=\"$body\"" "export FREESOUND_API_KEY=\"$mark\""
hides "unquoted environment assignment" "FREESOUND_API_KEY=$body" "FREESOUND_API_KEY=$mark"
hides "JSON field" "{\"apiKey\": \"$body\"}" "{\"apiKey\": \"$mark\"}"
hides "JSON inside quoted string" "\"{\\\"api_key\\\": \\\"$body\\\"}\"" "\"{\\\"api_key\\\": \\\"$mark\\\"}\""
hides "YAML field" "  client_secret: $body" "  client_secret: $mark"
hides "UUID assigned to token" "AUTH_TOKEN=$uuid" "AUTH_TOKEN=$mark"
hides "command line flag" "--token=$body" "--token=$mark"
hides "typed GDScript assignment" "var api_key: String = \"$body\"" "var api_key: String = \"$mark\""
hides "diff line" "+API_KEY=$body" "+API_KEY=$mark"
phrase="correct horse ""battery"
symbols="hunter!""pass"
hides "password without digits when quoted" "password: \"$phrase\"" "password: \"$mark\""
hides "password with symbol" "DB_PASSWORD=$symbols" "DB_PASSWORD=$mark"
hides "Authorization header" "Authorization: $body" "Authorization: $mark"
hides "Authorization header with scheme" "curl -H 'Authorization: Token $body' url" "curl -H 'Authorization: Token $mark' url"
hides "Bearer value" "send Bearer $body now" "send Bearer $mark now"

begin="-----BEGIN ""OPENSSH PRIVATE KEY-----"
end="-----END ""OPENSSH PRIVATE KEY-----"
hides "private key block" "a"$'\n'"$begin"$'\n'"$body$body"$'\n'"$end"$'\n'"b" "a"$'\n'"$mark"$'\n'"b"
hides "private key block cut off before end line" "$begin"$'\n'"$body$body" "$mark"

keeps "git hash" "commit $hex"
keeps "UUID" "id $uuid"
keeps "Godot uid" 'uid://c7xk2m9qpl4ab'
keeps "Godot uid assigned to key" 'key = "uid://c7xk2m9qpl4ab"'
keeps "Proton uid" "linkId: $body=="
keeps "environment variable placeholder" 'LINEAR_API_KEY=$LINEAR_API_KEY'
keeps "braced environment placeholder" '"apiKey": "{env:LINEAR_API_KEY}"'
keeps "angle bracket placeholder" 'API_KEY=<your key>'
keeps "GitHub Actions secret reference" 'token: ${{ secrets.GITHUB_TOKEN }}'
keeps "keycode assignment" 'key = event.keycode'
keeps "dictionary key field" '{"key": "name"}'
keeps "item key" 'key = &"training_ball_02"'
keeps "token count" 'max_tokens: 200000'
keeps "password field type" 'password: String'
keeps "function call assigned to token" 'token = read_token_v2(path1)'
keeps "indexed environment read" 'api_key = os.environ["API_KEY2"]'
keeps "Authorization header built from variable" 'Authorization: Bearer $TOKEN'
keeps "bearer in prose" 'Bearer authentication-is-required'
keeps "private key header named in code" "if line.startswith(\"$begin\"):"
keeps "kebab case word starting sk" 'sk-this-is-a-very-long-css-class'
keeps "empty output" ''
keeps "call with digits in name assigned to token" 'token = parseUtf8String(bytes)'
keeps "Vector2i typed variable" 'var key: Vector2i = Vector2i(1, 2)'
keeps "Vector2i typed parameter" 'func open(cell_key: Vector2i) -> void:'
keeps "Transform2D typed variable" 'var key: Transform2D = Transform2D.IDENTITY'
keeps "PackedInt32Array typed field" 'var secret: PackedInt32Array'
keeps "dotted path with digits assigned to key" 'key = item.sprite2d_texture'
keeps "class with digits calling method" 'private_key = Ed25519PrivateKey.generate()'
keeps "dotted path assigned to password" 'password = line_edit2.text'
keeps "private key header at end of quoted line" "marker = \"$begin\""

runs="ab1Cd2""Ef3Gh4Ij5Kl"
hides "key shaped like name with many digit runs" "FREESOUND_API_KEY=$runs" "FREESOUND_API_KEY=$mark"

# Two digit runs, so only the length and the case switches mark it as random.
long_key="aBcDeFgH1JkLmNoPqRsTuVwXyZaBcDeF2hIjKlMn"
hides "long key shaped like name with few digit runs" "API_KEY=$long_key" "API_KEY=$mark"
keeps "long camel case name with digit assigned to token" 'token = parseUtf8StringFromRawNetworkBytes'
keeps "long dotted name with digit assigned to password" 'password = self.defaultVector2iCellPositionKey'

named="$(jq -cn --arg line "if text == \"$begin\":" '{lines: [$line, "    return"]}')"
check "filter keeps lines after line that only names private key header" "$(run "$named")" ""

nested="$(jq -cn --arg key "ghp_$body" '{type: "text", file: {content: $key, numLines: 3}, list: [[{deep: $key}]]}')"
want="$(jq -cn --arg mark "$mark" '{type: "text", file: {content: $mark, numLines: 3}, list: [[{deep: $mark}]]}')"
check "filter hides nested strings and keeps other values" "$(run "$nested" | jq -c '.hookSpecificOutput.updatedToolOutput')" "$want"

blocks="$(jq -cn --arg key "ghp_$body" '[{type: "text", text: $key}]')"
check "filter hides MCP content blocks" "$(run "$blocks" | jq -r '.hookSpecificOutput.updatedToolOutput[0].text')" "$mark"

diff_lines="$(jq -cn --arg begin "+$begin" --arg body "+$body" --arg end "+$end" '{lines: [$begin, $body, $end, " after"]}')"
want="$(jq -cn --arg begin "+$begin" --arg mark "$mark" '{lines: [$begin, $mark, $mark, " after"]}')"
check "filter hides private key split across diff lines" "$(run "$diff_lines" | jq -c '.hookSpecificOutput.updatedToolOutput')" "$want"

image="$(jq -cn --arg data "AKIA$(printf 'Q7%.0s' {1..8})" '{type: "image", file: {base64: $data}}')"
check "filter keeps image bytes" "$(run "$image")" ""

event="$(run '{"stdout": "lin_api_'"$body"'"}' | jq -r '.hookSpecificOutput.hookEventName')"
check "filter names PostToolUse event" "$event" "PostToolUse"

# A key placed past the recursion limit makes hiding fail.
deep="$(python3 -c 'print("{\"tool_response\": " + "[" * 900 + "\"x\"" + "]" * 900 + "}")')"
withheld="$(printf '%s' "$deep" | "$hook" | grep -c 'output withheld')"
check "filter withholds output when hiding fails" "$withheld" "1"
named_error="$(printf '%s' "$deep" | "$hook" | grep -c 'with RecursionError]')"
check "filter names error type when withholding" "$named_error" "1"

printf 'not json' | "$hook" >/dev/null 2>&1
check "filter exits 2 when input is not JSON" "$?" "2"

long="$(python3 -c 'print("key=" * 50000 + "a" * 200000 + " sk-" + "a" * 100000 + " Authorization:" * 5000)')"
started="$(date +%s%N)"
printf '%s' "$long" | jq -Rs '{tool_response: {stdout: .}}' | "$hook" >/dev/null
milliseconds=$((($(date +%s%N) - started) / 1000000))
check "filter finishes long input within 1000 ms" "$((milliseconds < 1000))" "1"

echo "secret-filter: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
