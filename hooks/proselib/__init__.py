"""The prose rules for PR and Linear issue text; hooks/README.md lists what they read and skip."""

from proselib.command import pull_request_texts
from proselib.linear import SAVE_TOOLS, issue_texts
from proselib.rules import hits_in

REPORTED_HITS = 8


def texts_in(payload):
    """Yields a (surface, text, lines) triple for each text the tool call would post."""
    tool_name = payload.get("tool_name")
    tool_input = payload.get("tool_input") or {}

    if tool_name == "Bash":
        for field, text in pull_request_texts(tool_input.get("command") or "", payload.get("cwd") or ""):
            yield f"PR {field}", text, None
    elif tool_name in SAVE_TOOLS:
        for field, text, lines in issue_texts(tool_input):
            yield f"issue {field}", text, lines


def deny_reason(payload):
    """The message that names every hit and what to write instead, or None when the text passes."""
    found = [
        f'{hit.rule} in the {surface}, in "{hit.snippet}". {hit.advice}'
        for surface, text, lines in texts_in(payload)
        for hit in hits_in(text)
        if lines is None or hit.line in lines
    ]

    if not found:
        return None

    return "Prose rules:\n" + "\n".join(f"- {line}" for line in found[:REPORTED_HITS])
