#!/usr/bin/env python3
"""Denies a foreground Bash call that runs a layout capture, a Godot import or headless run, or the GUT suite.

A foreground run holds the user's messages until it ends, and one of these can hang for minutes.
The line is split by the scanner that sleep-guard.py and runner-pipe-guard.py use, and only command words count.
So `grep capture.sh f`, `shellcheck .ci/run_gut.sh` and a commit message naming godot pass.
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from scannerlib.scanner import parse
from scannerlib.words import is_command_query, name_of, resolve

SLOW_SCRIPTS = {"capture.sh", "run_gut.sh"}
SLOW_GODOT_FLAGS = {"--import", "--headless"}

MESSAGE = (
    "{program} in the foreground holds the user's messages until it ends. "
    "Send the same command again with `run_in_background: true`, "
    "and read its result from the completion notification and output file before you report."
)


def slow_program(text):
    """Returns the first capture, suite run or slow Godot call in a command line, else None."""

    for command in parse(text):
        if is_command_query(command.words):
            continue

        words, script = resolve(command.words)
        name = name_of(words)

        if name in SLOW_SCRIPTS:
            return name

        if name == "godot" and SLOW_GODOT_FLAGS.intersection(words[1:]):
            return "A Godot import or headless run"

        if script is not None:
            found = slow_program(script)

            if found:
                return found

    return None


def main():
    try:
        payload = json.load(sys.stdin)
        tool_input = payload.get("tool_input") or {}
        foreground = tool_input.get("run_in_background") is not True
        program = None

        if payload.get("tool_name") == "Bash" and foreground:
            program = slow_program(tool_input.get("command") or "")
    # Fails open so a parser bug never blocks a command.
    except Exception:  # noqa: BLE001
        program = None

    if not program:
        print("{}")

        return

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": MESSAGE.format(program=program),
                }
            }
        )
    )


if __name__ == "__main__":
    main()
