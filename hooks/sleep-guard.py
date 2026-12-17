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


def runs_sleep(scanner, text):
    for command in scanner.parse(text):
        if scanner.is_command_query(command.words):
            continue

        words, script = scanner.resolve(command.words)

        if scanner.name_of(words) == "sleep":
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
