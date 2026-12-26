#!/usr/bin/env python3
"""Denies a Bash command too long to read at a glance in a permission prompt.

The text of a commit message, or of a title or body given to gh, is left out of the count, since it is prose to read rather than steps to run.
"""

import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from guardlib.git_facts import runs_git
from guardlib.shell_runs import SCANNER, name_of, runs_of

MAX_CHARACTERS = 400

DENY_REASON = (
    "This command is {length} characters and the limit is {limit}, not counting message and body text. "
    "Josh reads each command in a permission prompt, so send one step per Bash call, as several calls in one message. "
    "Use Read, Edit and Write for file content. "
    "Do not move the steps into a script file to get under the limit, since that hides them from the prompt."
)

# A short cluster such as `-am` takes the message as its next word.
COMMIT_MESSAGE_FLAG = re.compile(r"-[a-zA-Z]*m|--message")
GH_PROSE_FLAG = re.compile(r"-[btn]|--(?:body|title|notes|subject)")
GH_FIELD_FLAG = re.compile(r"-[fF]|--(?:raw-)?field")
PROSE_FIELD = re.compile(r"(?:body|title)=")
READS_MESSAGE_FROM_INPUT = re.compile(r"-F|--file|--body-file|--notes-file")
# The parser leaves this where a substitution was, and lists what it ran as commands of their own.
SUBSTITUTION = "$()"
UNQUOTED_HEREDOC = re.compile(r"<<-?[ \t]*\w")
RUNS_IN_HEREDOC = re.compile(r"\$\(|`")


def prose_values(run):
    """The words of one command that are message, title or body text."""
    is_commit = runs_git(run, "commit")

    if not is_commit and name_of(run.words) != "gh":
        return []

    prose_flag = COMMIT_MESSAGE_FLAG if is_commit else GH_PROSE_FLAG
    values = []

    for flag, value in zip(run.words, run.words[1:] + [""], strict=True):
        name, equals, joined = flag.partition("=")

        if prose_flag.fullmatch(name):
            values.append(joined if equals else value)
        elif not is_commit and GH_FIELD_FLAG.fullmatch(flag) and PROSE_FIELD.match(value):
            values.append(value)

    return values


def takes_input_as_prose(run):
    """Whether a heredoc fed to the command is its message, as with `git commit -F -`."""
    is_writer = runs_git(run, "commit") or name_of(run.words) == "gh"
    pairs = zip(run.words, run.words[1:], strict=False)

    return is_writer and any(READS_MESSAGE_FROM_INPUT.fullmatch(flag) and value == "-" for flag, value in pairs)


def prose_length(command):
    """How many characters of the command are prose."""
    runs, _ = runs_of(SCANNER, command)
    values = [value for run in runs for value in prose_values(run)]
    fed_by_cat = any(SUBSTITUTION in value for value in values)
    length = sum(len(value.replace(SUBSTITUTION, "")) for value in values)

    for run in runs:
        if not (takes_input_as_prose(run) or (fed_by_cat and run.words == ["cat"])):
            continue

        for body in run.bodies:
            # The shell runs a substitution inside a heredoc whose tag has no quotes.
            if not (UNQUOTED_HEREDOC.search(command) and RUNS_IN_HEREDOC.search(body)):
                length += len(body)

    return length


def main():
    try:
        payload = json.load(sys.stdin)
        command = (payload.get("tool_input") or {}).get("command") or ""
        length = len(command.strip()) if payload.get("tool_name") == "Bash" else 0

        if length > MAX_CHARACTERS:
            length -= prose_length(command)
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
                    "permissionDecisionReason": DENY_REASON.format(length=length, limit=MAX_CHARACTERS),
                }
            }
        )
    )


if __name__ == "__main__":
    main()
