#!/usr/bin/env python3
"""Denies a Bash command too long to read at a glance in a permission prompt.

The text of a commit message, a title or a body is left out of the count, because it is prose to read rather than steps to run.
"""

import json
import re
import sys

MAX_CHARACTERS = 400

MESSAGE = (
    "This command is {length} characters and the limit is {limit}, not counting message and body text. "
    "Josh reads each command in a permission prompt, so send one step per Bash call, as several calls in one message. "
    "Use Read, Edit and Write for file content. "
    "Do not move the steps into a script file to get under the limit, since that hides them from the prompt."
)

# The flags whose value is prose: a git commit message, and the title or body of a gh call.
PROSE_FLAG = r"(?:(?<=\s)(?:-m|-b|-t|--message|--body|--title)[ =]|(?<=\s)-[fF] (?:body|title)=)"
HEREDOC_VALUE = r"\"\$\(cat <<-?\s*(?P<mark>['\"]?)(?P<tag>\w+)(?P=mark)\n.*?\n\s*(?P=tag)\n\s*\)\""
QUOTED_VALUE = r"\"(?:\\.|[^\"\\])*\"|'[^']*'"
PROSE = re.compile(rf"(?P<flag>{PROSE_FLAG})(?:{HEREDOC_VALUE}|{QUOTED_VALUE})", re.DOTALL)
TAKES_PROSE = re.compile(r"\b(?:git\b[^\n;|&]*\bcommit|gh)\b")


def counted_length(command):
    """The command's length without the prose it passes to git commit or gh."""
    text = command.strip()

    if TAKES_PROSE.search(text):
        text = PROSE.sub(lambda match: match["flag"], text)

    return len(text)


def main():
    try:
        payload = json.load(sys.stdin)
        command = (payload.get("tool_input") or {}).get("command") or ""
        length = counted_length(command) if payload.get("tool_name") == "Bash" else 0
    # Fails open so a bug here never blocks a command.
    except Exception:  # noqa: BLE001
        length = 0

    if length <= MAX_CHARACTERS:
        print("{}")

        return

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": MESSAGE.format(length=length, limit=MAX_CHARACTERS),
                }
            }
        )
    )


if __name__ == "__main__":
    main()
