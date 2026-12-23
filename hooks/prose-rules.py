#!/usr/bin/env python3
"""Runs the prose rules alone, for plugins/prose-rules.js; Claude Code reaches them through em-dash.py."""

import json
import os
import sys
import traceback

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from proselib import deny_reason


def main():
    reason = None

    try:
        reason = deny_reason(json.load(sys.stdin))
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
