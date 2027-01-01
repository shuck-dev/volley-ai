#!/usr/bin/env python3
"""Hides API keys in every tool's output before Claude reads it, as a PostToolUse hook on all tools.

The replacement keeps the tool's output shape, because Claude Code drops one that does not match and shows the original.
When hiding fails or runs too long, every string is withheld instead.
"""

import json
import os
import signal
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from guardlib.secret_shapes import hide_in

TIME_LIMIT_SECONDS = 5
WITHHELD = "[output withheld: the key filter failed on it with {error_name}]"
UNREADABLE = "secret-filter could not read this tool output, so it may hold keys. Do not repeat any of it."

# Claude Code checks these values, so withholding keeps them to keep the output's shape.
SHAPE_FIELDS = ("type", "mode")


class TookTooLong(Exception):
    pass


def stop_waiting(signal_number, frame):
    raise TookTooLong


def withhold(value, message):
    if isinstance(value, str):
        return message

    if isinstance(value, list):
        return [withhold(item, message) for item in value]

    if isinstance(value, dict):
        return {
            name: item if name in SHAPE_FIELDS else withhold(item, message)
            for name, item in value.items()
        }

    return value


def hidden_or_withheld(response):
    signal.signal(signal.SIGALRM, stop_waiting)
    signal.alarm(TIME_LIMIT_SECONDS)

    try:
        return hide_in(response)
    # Any failure withholds the output, since showing it raw could print a key.
    except Exception as error:  # noqa: BLE001
        # The exception's text could quote the output, so only its type is shown.
        return withhold(response, WITHHELD.format(error_name=type(error).__name__))
    finally:
        signal.alarm(0)


def main():
    try:
        response = json.load(sys.stdin)["tool_response"]
    except (ValueError, KeyError, TypeError, RecursionError):
        # The shape is unknown here, so no replacement would be accepted.
        print(UNREADABLE, file=sys.stderr)

        return 2

    replacement = hidden_or_withheld(response)

    if replacement == response:
        return 0

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PostToolUse",
                    "updatedToolOutput": replacement,
                }
            }
        )
    )

    return 0


if __name__ == "__main__":
    sys.exit(main())
