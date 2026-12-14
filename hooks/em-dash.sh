#!/usr/bin/env bash
# Bans U+2014 and the spaced-hyphen connector on prose surfaces.
# Bash is scanned only when it writes prose, since a search pattern may contain a dash.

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
    *.gd|*.tscn|*.tres|*.cfg|*.json|*.yml|*.yaml|*.sh|*.gdshader|*.uid|*.py|*.js|*.ts|*.awk|*.toml|*.ini|*.css) return 0 ;;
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

  # A spaced hyphen between words is a prose connector, but "word ->word" is not.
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

# A <script> or <style> block in an HTML page is code, so the hyphen check skips it.
# The text around the blocks is prose and stays.
# The em-dash check still sees the original text.
strip_html_code() {
  awk '
    { text = text (NR > 1 ? "\n" : "") $0 }
    END {
      lower = tolower(text)
      while (match(lower, /<(script|style)[^>]*>/)) {
        open = RSTART
        name = (substr(lower, open + 1, 6) == "script") ? "script" : "style"
        rest = open + RLENGTH
        close_at = index(substr(lower, rest), "</" name)
        if (close_at == 0) { end = length(lower) }
        else {
          end = rest + close_at - 1
          while (end < length(lower) && substr(lower, end, 1) != ">") end++
        }
        text = substr(text, 1, open - 1) substr(text, end + 1)
        lower = substr(lower, 1, open - 1) substr(lower, end + 1)
      }
      print text
    }
  '
}

# Prose in an HTML page is checked, so the page leaves its code blocks behind first.
prose_text() {
  case "$1" in
    *.html|*.htm) strip_html_code | strip_markdown_code ;;
    *) strip_markdown_code ;;
  esac
}

# A lone "-" is shell syntax after a flag (python3 -I - <<EOF, git apply -p1 -).
# It is also syntax when it feeds a heredoc, redirect, or pipe.
strip_shell_dashes() {
  sed -E \
    -e 's/(^|[[:space:]])(-[[:alnum:]-]+)[[:space:]]+-([[:space:]]|$)/\1\2\3/g' \
    -e 's/(^|[[:space:]])-[[:space:]]*(<|\||$)/\1\2/g'
}

# A heredoc fed to an interpreter (python3 - <<EOF) or redirected into a code file (cat > tool.gd <<EOF) carries code.
# Its body therefore leaves the prose checks.
# A shell heredoc (bash <<EOF) can hold a commit, so its body stays.
# A line opening two heredocs keeps both bodies.
CODE_INTERPRETER='^(python[0-9.]*|node|deno|bun|awk|gawk|mawk|perl|ruby|jq|sed|godot[[:alnum:]._-]*)$'
CODE_TARGET='>>?[[:space:]]*[^[:space:]]*\.(gd|tscn|tres|cfg|json|yml|yaml|sh|gdshader|py|js|ts|awk|toml|ini)([[:space:]);]|$)'
HEREDOC_OPEN="(^|[^<])<<-?[[:space:]]*[\"']?([A-Za-z_][A-Za-z0-9_]*)[\"']?"
strip_code_heredocs() {
  local line delimiter="" segment first

  while IFS= read -r line || [ -n "$line" ]; do
    if [ -n "$delimiter" ]; then
      if [[ "$line" =~ ^[[:space:]]*"$delimiter"[[:space:]]*$ ]]; then
        delimiter=""
        printf '%s\n' "$line"
      fi
      continue
    fi
    printf '%s\n' "$line"
    [[ "$line" =~ $HEREDOC_OPEN ]] || continue
    local name="${BASH_REMATCH[2]}"
    [ "$(grep -oE '(^|[^<])<<[^<]' <<<"$line" | wc -l)" -eq 1 ] || continue
    segment="${line%%<<*}"
    segment="${segment##*[;&|(\{]}"
    read -r first _ <<<"$segment"

    while [[ "$first" == *=* ]]; do
      segment="${segment#*"$first"}"
      read -r first _ <<<"$segment"
    done

    if [[ "${first##*/}" =~ $CODE_INTERPRETER ]] || [[ "$line" =~ $CODE_TARGET ]]; then
      delimiter="$name"
    fi
  done
}

case "$tool_name" in
  Bash)
    command="$(jq -r '.tool_input.command // empty' <<<"$input")"
    [ -n "$command" ] || allow
    # Other redirects and heredocs only get the em-dash check.
    # Their hyphens are flags, stdin markers (python3 -), or arithmetic.
    prose="$(printf '%s' "$command" | strip_code_heredocs)"

    if echo "$prose" | grep -qE '(^|[;&|[:space:]])(git commit|gcmsg|gc(f|x|d|h|r|t|i|st|pf|bd|v)!?)([[:space:]]|$)|gh pr (create|edit)|>>?[[:space:]]*[^[:space:]]*\.(md|txt)([[:space:]]|$)'; then
      check_scan "$command" 1
      check_scan "$(printf '%s' "$prose" | strip_shell_dashes)"
    elif echo "$command" | grep -qE '>>?[[:space:]]*[^[:space:]]*\.(gd|tres|tscn|cfg|json|yml|yaml|sh|py)|<<'; then
      check_scan "$command" 1
    fi
    ;;
  Edit)
    file_path="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
    scan="$(jq -r '.tool_input.new_string // empty' <<<"$input")"
    check_scan "$scan" 1
    is_code_file "$file_path" || check_scan "$(printf '%s' "$scan" | prose_text "$file_path")"
    ;;
  Write)
    file_path="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
    scan="$(jq -r '.tool_input.content // empty' <<<"$input")"
    check_scan "$scan" 1
    is_code_file "$file_path" || check_scan "$(printf '%s' "$scan" | prose_text "$file_path")"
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
