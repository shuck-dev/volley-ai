#!/usr/bin/env bash
# Em-dash / spaced-hyphen prose guard, ported from em-dash.js (OpenCode plugin).
# That was itself ported from em-dash-pre-tool.sh.
# Bans U+2014 and the spaced-hyphen connector ( word - word ) on every prose surface.
# Per feedback_no_em_dashes.
#
# Scanning rules, mirroring the JS:
#   - Bash: scans ONLY commands that write prose to a permanent surface.
#     Those are a commit message, a PR create/edit, or a redirect into a text file.
#     A command can legitimately CONTAIN an em dash as a search pattern.
#     Other redirects and heredocs get only the em-dash check.
#     Bash flags legitimately contain hyphens.
#   - Edit: scan only the written side (new_string), never old_string.
#   - Write: scan content.
#   - Linear MCP tools (mcp__linear__save_*): scan body/description/title in full.
#
# Fail open: unparseable input or an unhandled tool/field always allows.

set -uo pipefail

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input")"

allow() { echo '{}'; exit 0; }
deny() {
  local reason="$1"
  jq -n --arg reason "$reason" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
}

EM=$'\xe2\x80\x94' # U+2014


is_code_file() {
  case "$1" in
    *.gd|*.tscn|*.tres|*.cfg|*.json|*.yml|*.yaml|*.sh|*.gdshader|*.uid|*.py|*.js|*.ts|*.awk|*.toml|*.ini) return 0 ;;
    *) return 1 ;;
  esac
}
check_scan() {
  local scan="$1"
  local skip_hyphen_check="${2:-}"
  [ -n "$scan" ] || return 0
  if printf '%s' "$scan" | grep -qF "$EM"; then
    deny "U+2014 (em dash) detected in tool input. The em dash is banned on every surface per feedback_no_em_dashes. Replace with a comma, semicolon, period, or parentheses, then retry."
  fi
  if [ -n "$skip_hyphen_check" ]; then
    return 0
  fi
  # Spaced-hyphen prose connector: [^ ] - (?!>)[^ ]  i.e. "word - word" but not "word ->word"
  if printf '%s' "$scan" | strip_quoted_bullets | grep -qE '[^ ] - [^>][^ ]|[^ ] - $'; then
    deny "Spaced-hyphen prose connector ( word - word ) detected. A hyphen as prose punctuation is banned per feedback_no_em_dashes. Replace with a comma, semicolon, period, or parentheses, then retry."
  fi
}

# A bullet inside a blockquote ("> - item") is a list marker, not prose.
# The quote mark must open the line, a quoted string, or an escaped newline.
strip_quoted_bullets() {
  sed -E "s/(^|\\\\n|[\"'])([[:space:]]*>)+[[:space:]]+-[[:space:]]/\1/g"
}

# Inline code spans and fenced blocks are code, not prose, so the hyphen check skips them.
# The em-dash check still sees the original text.
strip_markdown_code() {
  awk '/^[[:space:]]*```/ { fenced = !fenced; next } !fenced { gsub(/`[^`]*`/, "code"); print }'
}

# A lone "-" is shell syntax, not prose, as a stdin argument after a flag.
# Examples are python3 -I - <<EOF and git apply -p1 -.
# It is also syntax when it feeds a heredoc, redirect, or pipe.
strip_shell_dashes() {
  sed -E \
    -e 's/(^|[[:space:]])(-[[:alnum:]-]+)[[:space:]]+-([[:space:]]|$)/\1\2\3/g' \
    -e 's/(^|[[:space:]])-[[:space:]]*(<|\||$)/\1\2/g'
}

case "$tool_name" in
  Bash)
    cmd="$(jq -r '.tool_input.command // empty' <<<"$input")"
    [ -n "$cmd" ] || allow
    # Prose surfaces (commit messages, PR bodies, redirects into .md/.txt) get both checks.
    # Other redirects and heredocs only get the em-dash check.
    # Their hyphens are flags, stdin markers (python3 -), or arithmetic.
    if echo "$cmd" | grep -qE '(^|[;&|[:space:]])(git commit|gcmsg|gc(f|x|d|h|r|t|i|st|pf|bd|v)!?)([[:space:]]|$)|gh pr (create|edit)|>>?[[:space:]]*[^[:space:]]*\.(md|txt)([[:space:]]|$)'; then
      check_scan "$(printf '%s' "$cmd" | strip_shell_dashes)"
    elif echo "$cmd" | grep -qE '>>?[[:space:]]*[^[:space:]]*\.(gd|tres|tscn|cfg|json|yml|yaml|sh|py)|<<'; then
      check_scan "$cmd" 1
    fi
    ;;
  Edit)
    file_path="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
    scan="$(jq -r '.tool_input.new_string // empty' <<<"$input")"
    check_scan "$scan" 1
    is_code_file "$file_path" || check_scan "$(printf '%s' "$scan" | strip_markdown_code)"
    ;;
  Write)
    file_path="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
    scan="$(jq -r '.tool_input.content // empty' <<<"$input")"
    check_scan "$scan" 1
    is_code_file "$file_path" || check_scan "$(printf '%s' "$scan" | strip_markdown_code)"
    ;;
  mcp__linear__save_*)
    scan="$(jq -r '[.tool_input.body, .tool_input.description, .tool_input.title, .tool_input.content] | map(select(. != null)) | join("\n")' <<<"$input")"
    check_scan "$scan"
    ;;
  *)
    allow
    ;;
esac

allow
