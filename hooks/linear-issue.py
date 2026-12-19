#!/usr/bin/env python3
"""Shared by the Python Linear issue hooks: which tools save an issue, a save's fields in one shape, and the API call.
The bash hooks source linear-issue.sh instead. A hook asks is_issue_save_tool, as the connector renamed its tools once.
"""

import json
import os
import re
import subprocess

LINEAR_API_URL = os.environ.get("LINEAR_API_URL") or "https://api.linear.app/graphql"
UUID_PATTERN = re.compile(r"[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}")
ISSUE_SAVE_TOOLS = {
    "mcp__linear__save_issue",
    "mcp__linear__CreateIssue",
    "mcp__linear__UpdateIssue",
}
BULK_UPDATE_TOOL = "mcp__linear__BulkUpdateIssue"
API_TIMEOUT_SECONDS = 15
LABEL_OPERATIONS = ("add", "remove")


class GraphQLError(Exception):
    pass


def is_issue_save_tool(tool_name):
    return tool_name in ISSUE_SAVE_TOOLS


def is_bulk_update_tool(tool_name):
    return tool_name == BULK_UPDATE_TOOL


def bulk_issue_ids(tool_input):
    """The issue id strings a BulkUpdateIssue lists under its issues field."""
    entries = tool_input.get("issues")

    if not isinstance(entries, list):
        return []

    return [text_of(entry["id"]) for entry in entries if isinstance(entry, dict) and not unset(entry.get("id"))]


def is_uuid(text):
    return UUID_PATTERN.fullmatch(text) is not None


def ascii_lower(text):
    return text.translate({code: code + 32 for code in range(ord("A"), ord("Z") + 1)})


def unset(value):
    """True for the values jq's `//` replaces: null and false."""

    return value is None or value is False


def text_of(value):
    """The string jq's tostring gives a scalar."""

    if isinstance(value, str):
        return value

    if isinstance(value, float) and value.is_integer():
        return str(int(value))

    return json.dumps(value, separators=(",", ":"))


def reference_of(value):
    """A team or project given as a string, or as an object with a key, id or name."""

    if isinstance(value, dict):
        for field in ("key", "id", "name"):
            if not unset(value.get(field)):
                return text_of(value[field])

        return ""

    return "" if unset(value) else text_of(value)


def cycle_request_of(cycle):
    """The cycle as {ref}, {type} or {date}, or None when the save names a cycle in a shape nobody reads."""

    if not isinstance(cycle, dict):
        return {"ref": text_of(cycle)}

    if cycle.get("type") is not None:
        return {"type": cycle["type"]}

    if cycle.get("id") is not None:
        return {"ref": cycle["id"]}

    if cycle.get("date") is not None:
        return {"date": cycle["date"]}

    return None


def label_list(value):
    return value if isinstance(value, list) else []


def added_labels(entry):
    """One label entry as label objects: a delta operation expands, a remove adds nothing."""

    if not isinstance(entry, dict):
        return [{"name": entry}]

    if entry.get("type") not in LABEL_OPERATIONS or not ("ids" in entry or "labels" in entry):
        return [entry]

    if entry["type"] != "add":
        return []

    labels = [{"id": label_id} for label_id in label_list(entry.get("ids"))]

    return labels + [added for label in label_list(entry.get("labels")) for added in added_labels(label)]


def issue_id_of(tool_input):
    """UpdateIssue nests the id under `issue`, and save_issue sends it at the top."""
    nested = tool_input.get("issue")

    if isinstance(nested, dict) and not unset(nested.get("id")):
        return text_of(nested["id"])

    return "" if unset(tool_input.get("id")) else text_of(tool_input["id"])


def save_fields(tool_input):
    """The fields the hooks read from a save's tool_input, whichever tool sent it."""
    cycle = tool_input.get("cycle")
    labels = [
        added
        for field in ("labels", "addLabels")
        for entry in label_list(tool_input.get(field))
        for added in added_labels(entry)
    ]

    return {
        "id": issue_id_of(tool_input),
        "team": reference_of(tool_input.get("team")),
        "project": reference_of(tool_input.get("project")),
        "project_cleared": "project" in tool_input and tool_input["project"] is None,
        "cycle": None if unset(cycle) else (cycle_request_of(cycle) or {}),
        "labels": labels,
    }


def graphql(query, variables):
    """Runs one GraphQL query and returns the data object, raising GraphQLError on any failure."""
    body = json.dumps({"query": query, "variables": variables})
    command = [
        "curl", "-sS", "--fail", "-m", str(API_TIMEOUT_SECONDS), LINEAR_API_URL,
        "-H", f"Authorization: {os.environ.get('LINEAR_API_KEY', '')}",
        "-H", "Content-Type: application/json",
        "-d", body,
    ]

    try:
        result = subprocess.run(command, capture_output=True, text=True, timeout=API_TIMEOUT_SECONDS + 5, check=False)
        response = json.loads(result.stdout)
    except (OSError, subprocess.SubprocessError, ValueError) as error:
        raise GraphQLError(str(error)) from error

    if result.returncode != 0 or not isinstance(response, dict):
        raise GraphQLError(f"curl exited {result.returncode}")

    if response.get("errors") is not None or response.get("data") is None:
        raise GraphQLError("the API answered with errors or no data")

    return response["data"]
