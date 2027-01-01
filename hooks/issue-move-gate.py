#!/usr/bin/env python3
"""Gates issue saves: denies a move to Dispatched that leaves the issue unassigned, and asks for an
UpdateIssue that changes more than status, cycle or the assignee to Josh.
The permissions.ask rule prompts on every UpdateIssue, so the ask is the second guard if that rule is dropped.
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from capacitylib.linear_access import dig, linear

GATED_TOOL = "mcp__linear__UpdateIssue"
MOVE_KEYS = {"issue", "state", "cycle"}
ASK_REASON = (
    "This issue update changes more than its status, its cycle or Josh as its assignee, "
    "so it needs his yes."
)
JOSH_ID = "19ea3ec5-a428-44f7-b085-a10fd3dd2cef"
DENY_REASON = (
    "A move to Dispatched needs an assignee. Add this field to the call and retry: "
    f'assignee: {{"id": "{JOSH_ID}"}}'
)
LOOKUP_TIMEOUT_SECONDS = 3
STATE_QUERY = "query StateById($id: String!) { workflowState(id: $id) { name } }"
ASSIGNEE_QUERY = "query IssueAssignee($id: String!) { issue(id: $id) { assignee { id } } }"


def is_move_only(tool_input):
    if not isinstance(tool_input, dict) or "issue" not in tool_input:
        return False

    allowed = set(MOVE_KEYS)

    if dig(tool_input, "assignee", "id") == JOSH_ID:
        allowed.add("assignee")

    return set(tool_input) <= allowed


def look_up(query, record_id):
    """The query's data, or None when Linear cannot be read."""

    try:
        return linear.graphql(query, {"id": record_id}, LOOKUP_TIMEOUT_SECONDS)
    # The error is never printed, since a timeout's message holds the API key.
    except linear.GraphQLError:
        print("issue-move-gate: could not read Linear, so the move is unchecked", file=sys.stderr)

        return None


def is_dispatched(state):
    """True for Dispatched given as a name, the started type or a state id."""

    if isinstance(state, dict):
        references = [state.get(key) for key in ("name", "type", "id")]
    else:
        references = [state]

    for reference in references:
        if not isinstance(reference, str):
            continue

        if linear.is_uuid(reference):
            reference = dig(look_up(STATE_QUERY, reference), "workflowState", "name") or ""

        # Linear resolves the started type to Dispatched.
        if linear.ascii_lower(reference) in ("dispatched", "started"):
            return True

    return False


def moved_issue_ids(tool_name, tool_input):
    if linear.is_bulk_update_tool(tool_name):
        return linear.bulk_issue_ids(tool_input)

    issue_id = linear.issue_id_of(tool_input)

    return [issue_id] if issue_id else []


def holds_unassigned_issue(issue_ids):
    """True when Linear answers that one of the issues has no assignee."""

    for issue_id in issue_ids:
        data = look_up(ASSIGNEE_QUERY, issue_id)

        # One failed lookup ends the search, so a hanging Linear costs a single timeout.
        if data is None:
            return False

        issue = dig(data, "issue")

        if isinstance(issue, dict) and "assignee" in issue and issue["assignee"] is None:
            return True

    return False


def leaves_dispatched_issue_unassigned(tool_name, tool_input):
    if not isinstance(tool_input, dict) or tool_input.get("assignee") is not None:
        return False

    if not is_dispatched(tool_input.get("state")):
        return False

    # An explicit null unassigns the issue, whoever holds it now.
    if "assignee" in tool_input:
        return True

    return holds_unassigned_issue(moved_issue_ids(tool_name, tool_input))


def decision(verdict, reason):
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": verdict,
            "permissionDecisionReason": reason,
        }
    }


def answer_for(event):
    if not isinstance(event, dict):
        return {}

    tool_name = event.get("tool_name")

    if not (linear.is_issue_save_tool(tool_name) or linear.is_bulk_update_tool(tool_name)):
        return {}

    tool_input = event.get("tool_input")

    if leaves_dispatched_issue_unassigned(tool_name, tool_input):
        return decision("deny", DENY_REASON)

    if tool_name != GATED_TOOL or is_move_only(tool_input):
        return {}

    return decision("ask", ASK_REASON)


def main():
    try:
        event = json.load(sys.stdin)
    except ValueError:
        # Fails closed: input the hook cannot read asks.
        event = {"tool_name": GATED_TOOL}

    print(json.dumps(answer_for(event)))


if __name__ == "__main__":
    main()
