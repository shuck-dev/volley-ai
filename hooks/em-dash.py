#!/usr/bin/env python3
"""Bans U+2014 and the spaced-hyphen prose connector; hooks/README.md lists the surfaces."""

import json
import re
import sys
import traceback

EM_DASH = "\u2014"
SPACE = r"[ \t\n\r\f\v]"
NON_SPACE = r"[^ \t\n\r\f\v]"

EM_MESSAGE = (
    "U+2014 (em dash) detected in tool input. The em dash is banned on every surface per "
    "feedback_no_em_dashes. Replace with a comma, semicolon, period, or parentheses, then retry."
)
HYPHEN_MESSAGE = (
    "Spaced-hyphen prose connector ( word - word ) detected. A hyphen as prose punctuation is banned per "
    "feedback_no_em_dashes. Replace with a comma, semicolon, period, or parentheses, then retry."
)

CODE_EXTENSIONS = (
    ".gd", ".tscn", ".tres", ".cfg", ".json", ".yml", ".yaml", ".sh", ".gdshader", ".gdshaderinc",
    ".uid", ".py", ".js", ".ts", ".awk", ".toml", ".ini", ".css",
)  # fmt: skip
HTML_EXTENSIONS = (".html", ".htm")

# A spaced hyphen between words is a prose connector, but "word ->word" is not.
SPACED_HYPHEN = re.compile(r"[^ ] - [^>][^ ]|[^ ] - $")
# A bullet inside a blockquote is a list marker.
# The quote mark opens the line, a quoted string or an escaped newline.
QUOTED_BULLET = re.compile(rf"(^|\\n|[\"'])({SPACE}*>)+{SPACE}+-{SPACE}")
INLINE_CODE = re.compile(r"`[^`]*`")
FENCE = re.compile(rf"^{SPACE}*```")
HTML_CODE_OPEN = re.compile(r"<(script|style)(?:[ \t\n/>]|\Z)", re.IGNORECASE | re.ASCII)

# A lone "-" is shell syntax after a flag (python3 -I - <<EOF, git apply -p1 -), or when it feeds a heredoc, redirect or pipe.
DASH_AFTER_FLAG = re.compile(rf"(^|{SPACE})(-(?:[^\W_]|-)+){SPACE}+-({SPACE}|$)")
DASH_BEFORE_REDIRECT = re.compile(rf"(^|{SPACE})-{SPACE}*(<|\||$)")

CODE_INTERPRETER = re.compile(r"python[0-9.]*|node|deno|bun|awk|gawk|mawk|perl|ruby|jq|sed|godot[\w.-]*")
# An interpreter counts only where a command starts, so a message that merely names one stays prose.
COMMAND_START = r"(?:^|[;&|({\n])[ \t]*(?:[A-Za-z_]\w*=[^ \t\n;&|]*[ \t]+|timeout[ \t]+[0-9a-z.]+[ \t]+)*(?:[^ \t\n;&|'\"]*/)?"
FLAGS = r"(?:[ \t]+-[^ \t\n'\"]+)*"
QUOTED = r"""(?:'[^']*'|"(?:\\.|[^"\\])*")"""
STDIN_DASH = re.compile(rf"({COMMAND_START}(?:{CODE_INTERPRETER.pattern}){FLAGS})[ \t]+-(?=[ \t\n]|$)")
INLINE_SCRIPT = re.compile(rf"({COMMAND_START}(?:{CODE_INTERPRETER.pattern}){FLAGS}[ \t]+-[A-Za-z]*[ce][ \t]+){QUOTED}")
FILTER_PROGRAM = re.compile(rf"({COMMAND_START}(?:jq|awk|gawk|mawk){FLAGS}[ \t]+)'[^']*'")
ARITHMETIC = re.compile(r"\$\(\((?:[^()\n]|\((?:[^()\n]|\([^()\n]*\))*\))*\)\)")
CODE_TARGET = re.compile(
    rf">>?{SPACE}*{NON_SPACE}*\.(gd|tscn|tres|cfg|json|yml|yaml|sh|gdshader|py|js|ts|awk|toml|ini)({SPACE}|[);]|$)"
)
HEREDOC_OPEN = re.compile(r"(^|[^<])<<-?" + SPACE + r"*[\"']?([A-Za-z_][A-Za-z0-9_]*)[\"']?")
HEREDOC_MARK = re.compile(r"(?:^|[^<])<<[^<]")
SEGMENT_START = re.compile(r"^.*[;&|({]")

PROSE_COMMAND = re.compile(
    rf"(^|[;&|]|{SPACE})(git commit|gcmsg|gc(f|x|d|h|r|t|i|st|pf|bd|v)!?)({SPACE}|$)"
    rf"|gh pr (create|edit)"
    rf"|>>?{SPACE}*{NON_SPACE}*\.(md|txt)({SPACE}|$)"
)
WRITES_FILE = re.compile(
    rf">>?{SPACE}*{NON_SPACE}*\.(gd|tres|tscn|cfg|json|yml|yaml|sh|py)|<<"
)


class Deny(Exception):
    pass


def any_line(pattern, text):
    return any(pattern.search(line) for line in text.split("\n"))


def drop_trailing_newlines(lines):
    return "\n".join(lines).rstrip("\n")


def check_scan(scan, skip_hyphen=False):
    if not scan:
        return

    if EM_DASH in scan:
        raise Deny(EM_MESSAGE)

    if skip_hyphen:
        return

    lines = [QUOTED_BULLET.sub(r"\1", line) for line in scan.split("\n")]

    if any(SPACED_HYPHEN.search(line) for line in lines):
        raise Deny(HYPHEN_MESSAGE)


def is_code_file(path):
    return path.lower().endswith(CODE_EXTENSIONS)


def strip_markdown_code(text):
    kept = []
    fenced = False

    for line in text.split("\n"):
        if FENCE.search(line):
            fenced = not fenced
        elif not fenced:
            kept.append(INLINE_CODE.sub("code", line))

    return drop_trailing_newlines(kept)


def strip_html_code(text):
    """Drops each script or style block; an unclosed one runs to the end."""

    while True:
        opening = HTML_CODE_OPEN.search(text)

        if opening is None:
            return text

        name = opening.group(1)
        end = len(text)
        tag_end = text.find(">", opening.start())

        if tag_end != -1:
            closer = re.compile(rf"</{name}[ \t\n]*>", re.IGNORECASE | re.ASCII).search(text, tag_end + 1)

            if closer:
                end = closer.end()

        text = text[: opening.start()] + text[end:]


def prose_text(path, text):
    if path.lower().endswith(HTML_EXTENSIONS):
        text = strip_html_code(text)

    return strip_markdown_code(text)


def strip_shell_code(command):
    """Drops the code a command carries outside heredocs: stdin dashes, inline scripts and arithmetic."""
    command = STDIN_DASH.sub(r"\1", command)
    command = INLINE_SCRIPT.sub(r"\1code", command)
    command = FILTER_PROGRAM.sub(r"\1code", command)

    return ARITHMETIC.sub("code", command)


def strip_shell_dashes(text):
    lines = []

    for line in text.split("\n"):
        line = DASH_AFTER_FLAG.sub(r"\1\2\3", line)
        lines.append(DASH_BEFORE_REDIRECT.sub(r"\1\2", line))

    return drop_trailing_newlines(lines)


def command_word(line):
    """The first word of the command that opens the heredoc on `line`, past any NAME=value words."""
    segment = line.split("<<", 1)[0]
    segment = SEGMENT_START.sub("", segment, count=1)
    words = segment.split()

    while words and "=" in words[0]:
        words.pop(0)

    return words[0] if words else ""


def opens_code_heredoc(line):
    """A heredoc fed to an interpreter, or redirected into a code file, carries code."""

    if len(HEREDOC_MARK.findall(line)) != 1:
        return False

    word = command_word(line).rsplit("/", 1)[-1]

    return bool(CODE_INTERPRETER.fullmatch(word) or CODE_TARGET.search(line))


def strip_code_heredocs(command):
    """Drops the body of each code heredoc. A shell heredoc (bash <<EOF) can hold a commit, so its body stays."""
    kept = []
    delimiter = None

    for line in command.split("\n"):
        if delimiter is not None:
            if re.fullmatch(rf"{SPACE}*{re.escape(delimiter)}{SPACE}*", line):
                delimiter = None
                kept.append(line)
            continue

        kept.append(line)
        opening = HEREDOC_OPEN.search(line)

        if opening and opens_code_heredoc(line):
            delimiter = opening.group(2)

    return drop_trailing_newlines(kept)


def check_bash(command):
    if not command:
        return

    prose = strip_code_heredocs(command)

    if any_line(PROSE_COMMAND, prose):
        check_scan(command, skip_hyphen=True)
        check_scan(strip_shell_dashes(strip_shell_code(prose)))
    elif any_line(WRITES_FILE, command):
        check_scan(command, skip_hyphen=True)


def check_file_text(path, text):
    check_scan(text, skip_hyphen=True)

    if not is_code_file(path):
        check_scan(prose_text(path, text))


def check_linear(tool_input):
    fields = [tool_input.get(name) for name in ("body", "description", "title", "content")]
    check_scan("\n".join(value for value in fields if isinstance(value, str)))


def check_event(payload):
    tool_name = payload.get("tool_name")
    tool_input = payload.get("tool_input") or {}

    if tool_name == "Bash":
        check_bash(tool_input.get("command") or "")
    elif tool_name == "Edit":
        check_file_text(tool_input.get("file_path") or "", tool_input.get("new_string") or "")
    elif tool_name == "Write":
        check_file_text(tool_input.get("file_path") or "", tool_input.get("content") or "")
    elif isinstance(tool_name, str) and tool_name.startswith("mcp__linear__"):
        check_linear(tool_input)


def main():
    reason = None

    try:
        check_event(json.load(sys.stdin))
    except Deny as denial:
        reason = str(denial)
    # Fails open so a parser bug never blocks a tool call, and leaves a trace.
    except Exception:  # noqa: BLE001
        traceback.print_exc()

    if reason is None:
        print("{}")

        return

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": reason,
                }
            }
        )
    )


if __name__ == "__main__":
    main()
