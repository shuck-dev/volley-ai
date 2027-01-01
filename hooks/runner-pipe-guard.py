#!/usr/bin/env python3
"""Denies a Bash command that pipes a project runner's output into another command.

A pipe hides the runner's exit code behind the last command's and lets `tail` or `head` cut the list of failed checks.
The scanner splits the command into simple commands the way a shell would, through quotes, `$(...)`, backticks, groups and heredocs.
Each simple command records the operator that follows it, so only a runner followed by a pipe is denied.
"""

import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from scannerlib.scanner import (  # noqa: F401
    ASSIGNMENT,
    PIPES,
    RESERVED_WORDS,
    SHELLS,
    TIMEOUT_VALUE_FLAGS,
    WRAPPERS,
    Scanner,
    parse,
)
from scannerlib.words import (  # noqa: F401
    base_name,
    is_command_query,
    name_of,
    resolve,
    shell_script_of,
    strip_flags,
)

# The names above are the scanner other guards load from this file.
RUNNER_PATH = re.compile(r"(^|/)(watch-ci\.sh|watch-merge\.sh)$|(^|/)\.ci/.*\.(sh|py)$")

MESSAGE = (
    "{runner} has its output piped into another command. The pipe replaces the runner's exit code with the last "
    "command's and lets a head or tail cut the list of failed checks, so a failure reads as a pass. "
    "Run it unpiped, or redirect it to a file and read the whole file: "
    "`{runner} ... > /tmp/runner.log 2>&1; echo exit=$?`."
)



def is_runner(words):
    if not words:
        return False

    if words[0].rsplit("/", 1)[-1] == "lefthook":
        rest = strip_flags(words[1:])

        return bool(rest) and rest[0] == "run"

    return bool(RUNNER_PATH.search(words[0]))


def runner_in(command):
    """Returns the runner a simple command runs, directly or through `bash -c`, else an empty string."""
    words, script = resolve(command.words)

    if is_runner(words):
        return "lefthook run" if words[0].rsplit("/", 1)[-1] == "lefthook" else words[0]

    for inner in parse(script or ""):
        found = runner_in(inner)

        if found:
            return found

    return ""


def piped_runners(text):
    found = []

    for command in parse(text):
        _, script = resolve(command.words)

        if script is not None:
            found.extend(piped_runners(script))

        runner = runner_in(command)
        piped = command.operator in PIPES or command.group_piped
        redirected = command.stdout_redirected and command.operator != "|&"

        if runner and piped and not redirected:
            found.append(runner)

    return found


def main():
    try:
        payload = json.load(sys.stdin)
        command = (payload.get("tool_input") or {}).get("command") or ""
        runners = piped_runners(command) if payload.get("tool_name") == "Bash" else []
    except Exception:  # noqa: BLE001
        runners = []

    if not runners:
        print("{}")

        return

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": MESSAGE.format(runner=runners[0]),
                }
            }
        )
    )


if __name__ == "__main__":
    main()

