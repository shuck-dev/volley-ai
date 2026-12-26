"""Reads a PreToolUse payload and prints a deny, failing open on anything unreadable."""

import json
import sys


def run_guard(reason_for):
    """Denies the call when reason_for(payload) returns a reason. A minion's own calls pass."""
    try:
        payload = json.load(sys.stdin)
        reason = None if payload.get("agent_id") else reason_for(payload)
    # Fails open so a malformed row or a parser bug never blocks a dispatch.
    except Exception:  # noqa: BLE001
        reason = None

    if not reason:
        print("{}")

        return

    decision = {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": reason,
    }
    print(json.dumps({"hookSpecificOutput": decision}))
