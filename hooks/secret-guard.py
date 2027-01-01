#!/usr/bin/env python3
"""Refuses printing a key file whole, one of its secrets or the environment, and writing the hidden-key marker.

A PreToolUse hook on Bash, Monitor, Read, Edit and Write.
Partial reads and other writes pass, and secret-filter.py hides any key they show.
"""

import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from guardlib.secret_dumps import dumped_in, read_dumps
from guardlib.secret_fields import field_printed_in
from guardlib.secret_shapes import MARKER
from scannerlib.scanner import parse
from scannerlib.words import base_name, resolve

FILE_DUMP = (
    "This prints all of {name}, which holds API keys. Read one field or a few lines instead: "
    "`jq '.model' <file>`, `grep -n 'name' <file>`, or Read with an offset and a limit of 200 lines "
    "or fewer. Editing and writing the file are fine."
)
ENVIRONMENT_DUMP = (
    "This prints the whole environment, which holds API keys. Read one variable instead: "
    "`printenv NAME` for one that holds no key, or `env | grep '^NAME_PREFIX'`."
)
FIELD_PRINT = (
    "This prints a secret from {name}, and a key printed alone cannot be hidden. Pass the value on "
    'without printing it: `VALUE="$(jq -r \'.path\' <file>)"` and then `"$VALUE"` in the command '
    "that needs it, or pipe it straight into that command. Writing the field is fine."
)
MARKER_WRITE = (
    "This would write the text that stands for a hidden key into a file, over the real key. "
    "Edit around the key's line, or change only the fields you need with `jq` on the file itself."
)

INTERPRETERS = ("python", "python3", "node", "ruby", "perl")


def writes_a_file(command_line):
    """True when some part of the command line can put its text into a file."""
    text = re.sub(r"[0-9&]?>\s*/dev/null|2>&1", "", command_line)

    for command in parse(text):
        _, script = resolve(command.words)

        if command.stdout_redirected:
            return True

        if script is not None and writes_a_file(script):
            return True

        names = {base_name(word) for word in command.words}

        if names & {"tee", "patch", "dd"} or ("git" in names and "apply" in names):
            return True

        edits_in_place = names & {"sed", "perl"} and any(
            re.match(r"-[a-zA-Z]*i|--in-place", word) for word in command.words
        )
        runs_code = names & set(INTERPRETERS) and (
            "<<" in command_line or {"-c", "-e"} & set(command.words)
        )

        if edits_in_place or runs_code:
            return True

    return False


def markers_on_disk(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as existing:
            return existing.read().count(MARKER)
    except OSError:
        return 0


def adds_marker(tool, tool_input):
    """True when the call leaves more markers in a file than it found there."""

    if tool == "Edit":
        new_count = (tool_input.get("new_string") or "").count(MARKER)

        return new_count > (tool_input.get("old_string") or "").count(MARKER)

    if tool == "Write":
        new_count = (tool_input.get("content") or "").count(MARKER)

        return new_count > 0 and new_count > markers_on_disk(
            tool_input.get("file_path") or ""
        )

    command_line = tool_input.get("command") or ""

    return MARKER in command_line and writes_a_file(command_line)


def refusal(payload):
    """Why the call is refused, or None."""
    tool = payload.get("tool_name")
    tool_input = payload.get("tool_input") or {}
    working_directory = payload.get("cwd") or os.getcwd()
    dumped = None

    if tool in ("Bash", "Monitor", "Edit", "Write") and adds_marker(tool, tool_input):
        return MARKER_WRITE

    if tool in ("Bash", "Monitor"):
        dumped = dumped_in(tool_input.get("command") or "", working_directory)
    elif tool == "Read":
        dumped = read_dumps(tool_input, working_directory)

    if dumped == "the environment":
        return ENVIRONMENT_DUMP

    if dumped:
        return FILE_DUMP.format(name=dumped)

    if tool not in ("Bash", "Monitor"):
        return None

    printed = field_printed_in(tool_input.get("command") or "", working_directory)

    return FIELD_PRINT.format(name=printed) if printed else None


def main():
    try:
        reason = refusal(json.load(sys.stdin))
    # Fails open so a parser bug never blocks a call, and secret-filter.py still hides the keys.
    except Exception:  # noqa: BLE001
        reason = None

    if reason is None:
        return 0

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

    return 0


if __name__ == "__main__":
    sys.exit(main())
