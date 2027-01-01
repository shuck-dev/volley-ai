#!/usr/bin/env python3
"""Answers {} to an issue update that only moves the issue (state, cycle), and asks for any other change.
The permissions.ask rule prompts on every UpdateIssue, so this hook is the second guard if that rule is dropped.
"""

import json
import sys

GATED_TOOL = "mcp__linear__UpdateIssue"
MOVE_KEYS = {"issue", "state", "cycle"}
ASK_REASON = "This issue update changes more than its status or cycle, so it needs Josh's yes."


def is_move_only(tool_input):
    return isinstance(tool_input, dict) and "issue" in tool_input and set(tool_input) <= MOVE_KEYS


def ask_answer():
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "ask",
            "permissionDecisionReason": ASK_REASON,
        }
    }


def answer_for(event):
    if not isinstance(event, dict) or event.get("tool_name") != GATED_TOOL:
        return {}

    if is_move_only(event.get("tool_input")):
        return {}

    return ask_answer()


def main():
    try:
        event = json.load(sys.stdin)
    except ValueError:
        # Fails closed: input the hook cannot read asks.
        event = {"tool_name": GATED_TOOL}

    print(json.dumps(answer_for(event)))


if __name__ == "__main__":
    main()
