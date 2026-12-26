#!/usr/bin/env python3
"""Denies a SendMessage to a memory-keeper that has already had its follow-ups."""

import re

from brieflib import MEMORY_KEEPER
from brieflib.answer import run_guard
from brieflib.transcript import launched_agent_id, load_rows, tool_results, tool_uses

FOLLOWUP_CAP = 6
# A launch brief with this line keeps the review ledger, one follow-up per twin result.
LEDGER_LINE = re.compile(r"^[ \t]*Ledger:", re.MULTILINE)


def keeper_handles(uses, results):
    """Every id or name a capped memory-keeper answers to, mapped to its agent id."""
    handles = {}

    for use in uses:
        launch = use.get("input") or {}

        if use.get("name") != "Agent" or launch.get("subagent_type") != MEMORY_KEEPER:
            continue

        if LEDGER_LINE.search(str(launch.get("prompt") or "")):
            continue

        result = results.get(use.get("id"))
        agent_id = launched_agent_id(result) if result else None

        if not agent_id:
            continue

        handles[agent_id] = agent_id

        if launch.get("name"):
            handles[launch["name"]] = agent_id

    return handles


def was_delivered(result):
    if result is None:
        return True

    return not result["is_error"] and result["data"].get("success") is not False


def count_followups(uses, results, handles, agent_id, current_id):
    count = 0

    for use in uses:
        if use.get("name") != "SendMessage" or use.get("id") == current_id:
            continue

        result = results.get(use.get("id"))
        resumed = result["data"].get("resumedAgentId") if result else None
        target = resumed or handles.get((use.get("input") or {}).get("to"))

        if target == agent_id and was_delivered(result):
            count += 1

    return count


def reason_for(payload):
    if payload.get("tool_name") != "SendMessage":
        return None

    rows = load_rows(payload["transcript_path"])
    uses = tool_uses(rows)
    results = tool_results(rows)
    handles = keeper_handles(uses, results)
    agent_id = handles.get((payload.get("tool_input") or {}).get("to"))

    if not agent_id:
        return None

    count = count_followups(uses, results, handles, agent_id, payload.get("tool_use_id"))

    if count < FOLLOWUP_CAP:
        return None

    return (
        f"followup-cap: this memory-keeper has had {count} follow-ups, the cap is {FOLLOWUP_CAP}. "
        "Send a fresh memory-keeper."
    )


if __name__ == "__main__":
    run_guard(reason_for)
