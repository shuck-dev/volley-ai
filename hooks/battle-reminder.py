#!/usr/bin/env python3
"""Tells the dispatcher to battle a PR after a successful `gh pr create`.

Never blocks: a parse failure, a failed create or an unrelated command emits nothing.
The PR number comes from the tool response's pull URL, else from the open PR on the create's own --head.
Quoted strings and heredoc bodies are data, so they are blanked before looking for the create.
Keep plugins/battle-reminder.js in step.
"""

import json
import re
import subprocess
import sys
from pathlib import Path

GH_LOOKUP_TIMEOUT_SECONDS = 5

# gh must sit where a command starts, so `echo "gh pr create"` or a grep for it stays quiet.
CREATE = re.compile(
    r"(^|[;&|(]|\n)\s*([A-Za-z_][A-Za-z0-9_]*=\S*\s+)*gh\s+pr\s+create(\s|\Z)"
)
PR_URL = re.compile(r"github\.com/[^/\"\s]+/[^/\"\s]+/pull/([0-9]+)")
HEAD_FLAG = re.compile(r"(?:--head|-H)[\s=]+[\"']?([^\s\"']+)")
REPO_FLAG = re.compile(r"(?:--repo|-R)[\s=]+[\"']?([^\s\"']+)")
HEREDOC = re.compile(r"(-?)[ \t]*[\"'\\]*([A-Za-z_][A-Za-z0-9_]*)")

REMINDER = (
    "battle-reminder: {subject} was just opened. Load the battle skill and battle it now, "
    "before ending the turn. A main PR gets its path-matched reviewers; an off-stream PR "
    "(a sweep, chore, docs, config or small fix) gets one reviewer, the best path-matched one, "
    "code-quality when nothing narrower fits."
)


def blank_data(command):
    """Returns the command with quoted strings and heredoc bodies blanked, line for line."""
    pending = []  # heredocs opened and not yet closed, as (strip_tabs, word)
    quote = ""
    in_body = False
    lines = []

    for line in command.split("\n"):
        if in_body:
            trimmed = line.lstrip("\t") if pending[0][0] else line

            if trimmed == pending[0][1]:
                pending.pop(0)
                in_body = bool(pending)

            lines.append("")
            continue

        text, quote = scan_line(line, quote, pending)
        lines.append(text)
        in_body = bool(pending) and quote == ""

    return "\n".join(lines)


def scan_line(line, quote, pending):
    """Returns the line with quoted text dropped, plus the quote still open at its end."""
    out = []
    position = 0

    while position < len(line):
        char = line[position]

        if quote == "'":
            if char == "'":
                quote = ""
            position += 1
        elif quote == '"':
            if char == "\\":
                position += 2
                continue

            if char == '"':
                quote = ""
            position += 1
        elif char == "\\":
            out.append(line[position : position + 2])
            position += 2
        elif char in "'\"":
            quote = char
            out.append("Q")
            position += 1
        elif line.startswith("<<", position) and not line.startswith("<<<", position):
            match = HEREDOC.match(line, position + 2)

            if match:
                pending.append((match.group(1) == "-", match.group(2)))

            out.append("<<")
            position += 2
        else:
            out.append(char)
            position += 1

    return "".join(out), quote


def create_failed(response):
    if not isinstance(response, dict):
        return False

    if response.get("is_error") is True:
        return True

    exit_code = response.get("exit_code")

    if exit_code is None or exit_code is False:
        exit_code = response.get("exitCode")

    if exit_code is None or exit_code is False:
        exit_code = 0

    return exit_code != 0


def number_from_response(response) -> str | None:
    """Returns the last pull URL's number anywhere in the response, or empty."""
    matches = PR_URL.findall(json.dumps(response, ensure_ascii=False))

    return matches[-1] if matches else None


def number_from_head(command, working_directory) -> str | None:
    """Returns the open PR number on the create's own --head, or empty.

    Only the create's --head names a branch, because the payload cwd is the session's, not where the command ran.
    """
    head_match = HEAD_FLAG.search(command)

    if not head_match or not working_directory or not Path(working_directory).is_dir():
        return None

    head = head_match.group(1).split(":", 1)[-1]
    repo_match = REPO_FLAG.search(command)
    repo_args = ["-R", repo_match.group(1)] if repo_match else []

    try:
        result = subprocess.run(
            ["gh", "pr", "list", *repo_args, "--head", head, "--state", "open",
             "--json", "number", "-q", ".[0].number"],
            cwd=working_directory,
            capture_output=True,
            text=True,
            timeout=GH_LOOKUP_TIMEOUT_SECONDS,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return None

    number = result.stdout.strip()

    return number if re.fullmatch(r"[0-9]+", number) else None


def reminder_for(payload):
    """Returns the reminder text for a payload, or None when the hook stays quiet."""

    if payload.get("tool_name") != "Bash":
        return None

    command = (payload.get("tool_input") or {}).get("command") or ""

    if not isinstance(command, str) or not CREATE.search(blank_data(command)):
        return None

    response = payload.get("tool_response")

    if create_failed(response):
        return None

    number = number_from_response(response)

    if not number:
        number = number_from_head(command, payload.get("cwd") or "")

    subject = f"PR #{number}" if number else "the PR just opened"

    return REMINDER.format(subject=subject)


def main():
    try:
        payload = json.load(sys.stdin)
        text = reminder_for(payload) if isinstance(payload, dict) else None
    # Never blocks, so a parser bug stays quiet.
    except Exception:  # noqa: BLE001
        text = None

    if text is None:
        return

    print(
        json.dumps(
            {"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": text}}
        )
    )


if __name__ == "__main__":
    main()
