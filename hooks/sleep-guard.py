#!/usr/bin/env python3
"""Denies a Bash command that runs `sleep`, alone, in a chain, in a loop body or inside `bash -c`.

Waiting on GitHub with a sleep guesses at the delay. The watch scripts wait for the event itself.
The parsing is runner-pipe-guard.py's scanner, loaded from its file so the two guards split a command line the same way.
Only the command word counts, so `grep sleep f`, `/sleep` paths and `git commit -m "sleep"` pass.
"""

import importlib.util
import json
import os
import sys

SCANNER_PATH = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "runner-pipe-guard.py"
)

MESSAGE = (
    "Do not wait with sleep. Run the watcher in the background instead: "
    "`scripts/pr/watch-ci.sh <pr> <sha>` waits for that sha's CI runs and ends on the mergeable line, "
    "`scripts/pr/watch-merge.sh` waits for a merge, and `gh event listen` waits for PR events."
)


def load_scanner():
    spec = importlib.util.spec_from_file_location("runner_pipe_guard", SCANNER_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)

    return module


def is_command_query(scanner, words):
    """True for `command -v sleep` and `command -V sleep`, which look a command up and run nothing."""

    for index, word in enumerate(words):
        if word.rsplit("/", 1)[-1] == "command":
            flags = []

            for flag in words[index + 1 :]:
                if flag == "--" or not flag.startswith("-"):
                    break

                flags.append(flag)

            return any(
                not flag.startswith("--") and "v" in flag.lower() for flag in flags
            )

        if not (
            scanner.ASSIGNMENT.match(word)
            or word in scanner.RESERVED_WORDS
            or word.rsplit("/", 1)[-1] in scanner.WRAPPERS
        ):
            return False

    return False


def runs_sleep(scanner, text):
    for command in scanner.parse(text):
        if is_command_query(scanner, command.words):
            continue

        words, script = scanner.resolve(command.words)

        if words and words[0].rsplit("/", 1)[-1] == "sleep":
            return True

        if script is not None and runs_sleep(scanner, script):
            return True

    return False


def main():
    try:
        payload = json.load(sys.stdin)
        command = (payload.get("tool_input") or {}).get("command") or ""
        denied = payload.get("tool_name") == "Bash" and runs_sleep(
            load_scanner(), command
        )
    # Fails open so a parser bug never blocks a command.
    except Exception:  # noqa: BLE001
        denied = False

    if not denied:
        print("{}")

        return

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": MESSAGE,
                }
            }
        )
    )


if __name__ == "__main__":
    main()
