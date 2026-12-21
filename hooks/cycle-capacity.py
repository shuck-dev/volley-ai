#!/usr/bin/env python3
"""Denies an issue save into a future cycle at or over capacity, and reports running totals after a save. Fails open when Linear cannot be read.
The rules live in trunk_dev_cycle/feedback_new_issues_skip_the_current_cycle.md and feedback_graduation_refills_upcoming_cycles.md.
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from capacitylib.bulk_gate import BulkGate
from capacitylib.capacity_gate import CapacityGate
from capacitylib.linear_access import Verdict, allow, linear, note


def main():
    try:
        payload = json.load(sys.stdin)

        tool_name = payload.get("tool_name") if isinstance(payload, dict) else None

        if not (linear.is_issue_save_tool(tool_name) or linear.is_bulk_update_tool(tool_name)):
            allow()

        if (payload.get("hook_event_name") or "PreToolUse") not in ("PreToolUse", "PostToolUse"):
            allow()

        if not isinstance(payload.get("tool_input") or {}, dict):
            allow()

        gate_class = BulkGate if linear.is_bulk_update_tool(tool_name) else CapacityGate
        gate_class(payload).run()
    except Verdict as verdict:
        print(json.dumps(verdict.output))
    # Fails open so a hook bug never blocks a save.
    except Exception as error:  # noqa: BLE001
        note(f"{type(error).__name__}: {error}; allowing the save unchecked")
        print("{}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
