#!/usr/bin/env python3
"""Output-length caps on Linear bodies, synthesis verdicts and reviewer inline comments.

State-only saves (field absent) pass.

PostToolUse on an issue save re-checks the saved description, since a `patch` edit carries no full body to pre-check.
The edit has landed by then, so the hook blocks with an instruction to cut the body back.
A save_issue response carries the description.
A CreateIssue response carries none, but its input held the whole body, which the PreToolUse check already measured.
An UpdateIssue that edits by `patch` reads the saved description back from Linear, and passes unchecked without LINEAR_API_KEY.
"""

import json
import os
import re
import subprocess
import sys

ISSUE_CAP = 600
COMMENT_CAP = 300
SYNTH_CAP = 300
INLINE_CAP = 300

LINEAR_API_URL = os.environ.get("LINEAR_API_URL") or "https://api.linear.app/graphql"
LINEAR_TIMEOUT_SECONDS = 15
DESCRIPTION_QUERY = "query($id: String!) { issue(id: $id) { description } }"

# The connector names its tools save_issue (old), CreateIssue and UpdateIssue (new).
# A rename silently drops the cap, so the names live in one list.
ISSUE_SAVE_TOOLS = (
    "mcp__linear__save_issue",
    "mcp__linear__CreateIssue",
    "mcp__linear__UpdateIssue",
)
COMMENT_TOOLS = ("mcp__linear__save_comment",)

ISSUE_MESSAGE = (
    "Issue body is {length} chars; the cap is {cap}. Cut the body to the ask and its criteria; "
    "genuine design depth goes in the linked doc or a Linear document, and build details drop. "
    "Never route the overflow into a comment or a second issue."
)
COMMENT_MESSAGE = (
    "Comment body is {length} chars; the cap is {cap}. Collapse to the clause that matters; "
    "push depth into the issue body, the linked doc, or the git log."
)
SYNTH_MESSAGE = (
    "Synthesis verdict body is {length} chars; the cap is {cap}. "
    "Collapse to the resolved-findings clause and the verdict; the inline threads carry the detail."
)
INLINE_MESSAGE = (
    "An inline review comment is {length} chars; the cap is {cap}. "
    "A finding is one clause: name the concern and the fix, anchored to the line. "
    "Push the reasoning into the dispatcher report, not the PR thread."
)
SAVED_MESSAGE = (
    "The saved issue body is now {length} chars; the cap is {cap}, and a patch is bound by it too. "
    "The edit already landed: cut the body back to {cap} now with a save that sends the full description. "
    "Never route the overflow into a comment or a second issue."
)

# These match one line at a time, as the grep calls they replace did.
SYNTH_BODY = re.compile(r"""(?<=-f body=["'])[^"'\n]*(?=["'])""")
PULL_COMMENT_PATH = re.compile(r"pulls/[^ \n]*/(reviews|comments)")
INLINE_BODY = re.compile(r'"body"[^\S\n]*:[^\S\n]*"((?:[^"\\\n]|\\.)*)"')


def string_field(mapping, name):
    value = mapping.get(name) if isinstance(mapping, dict) else None

    return value if isinstance(value, str) else ""


def walk(value):
    """Every value in a parsed document, parents before children, in document order."""
    yield value

    if isinstance(value, dict):
        for child in value.values():
            yield from walk(child)
    elif isinstance(value, list):
        for child in value:
            yield from walk(child)


def descriptions_in(document):
    for node in walk(document):
        if isinstance(node, dict) and isinstance(node.get("description"), str):
            yield node["description"]


def parsed_json_strings(document):
    for node in walk(document):
        if not isinstance(node, str):
            continue

        try:
            yield json.loads(node)
        except ValueError:
            continue


def saved_description(response):
    """The saved description sits on an object in the response, or inside a JSON text block; the first match is the issue's own."""

    for description in descriptions_in(response):
        return description

    for parsed in parsed_json_strings(response):
        for description in descriptions_in(parsed):
            return description

    return ""


def is_present(value):
    """jq's `//` treats null and false as absent."""

    return value is not None and value is not False


def edits_body(tool_input):
    """Only a body edit (description or patch) is measured, so a state-only save passes."""

    return is_present(tool_input.get("description")) or tool_input.get("patch") is not None


def is_patch_only(tool_input):
    return tool_input.get("description") is None and tool_input.get("patch") is not None


def read_description(issue_id):
    """The issue's saved description, read from Linear; empty when it cannot be read."""
    api_key = os.environ.get("LINEAR_API_KEY")

    if not api_key or not issue_id:
        return ""

    request = json.dumps({"query": DESCRIPTION_QUERY, "variables": {"id": issue_id}}, indent=2)
    try:
        # curl rather than urllib so the tests can stub it on the PATH.
        completed = subprocess.run(
            [
                "curl", "-sS", "--fail", "-m", str(LINEAR_TIMEOUT_SECONDS), LINEAR_API_URL,
                "-H", f"Authorization: {api_key}",
                "-H", "Content-Type: application/json",
                "-d", request,
            ],
            capture_output=True,
            text=True,
            check=True,
        )  # fmt: skip
        body = json.loads(completed.stdout)
    except (OSError, subprocess.SubprocessError, ValueError):
        return ""

    if not isinstance(body, dict) or body.get("errors") is not None or body.get("data") is None:
        return ""

    issue = (body["data"] or {}).get("issue")

    return string_field(issue, "description")


def block(reason):
    return {
        "decision": "block",
        "reason": reason,
        "hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": reason},
    }


def deny(reason):
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }


def check_saved_issue(payload):
    if payload.get("tool_name") not in ISSUE_SAVE_TOOLS:
        return None

    tool_input = payload.get("tool_input") or {}

    if not edits_body(tool_input):
        return None

    saved = saved_description(payload.get("tool_response"))

    # A patch-only edit through the new tools has no body in its input and none in its response.
    if not saved and payload["tool_name"] != "mcp__linear__save_issue" and is_patch_only(tool_input):
        saved = read_description(string_field(tool_input, "id"))

    if len(saved) > ISSUE_CAP:
        return block(SAVED_MESSAGE.format(length=len(saved), cap=ISSUE_CAP))

    return None


def check_body(tool_input, field, cap, message):
    body = string_field(tool_input, field)

    if len(body) > cap:
        return deny(message.format(length=len(body), cap=cap))

    return None


def check_command(command):
    # The synthesis cap is gated to bot-review.yml, on the -f body=... value.
    if "bot-review.yml" in command:
        match = SYNTH_BODY.search(command)

        if match and len(match.group()) > SYNTH_CAP:
            return deny(SYNTH_MESSAGE.format(length=len(match.group()), cap=SYNTH_CAP))

    # The inline cap applies to a POST to pulls/.../{reviews,comments}, and the worst "body" value is what counts.
    if PULL_COMMENT_PATH.search(command) and "POST" in command:
        worst = max((len(body) for body in INLINE_BODY.findall(command)), default=0)

        if worst > INLINE_CAP:
            return deny(INLINE_MESSAGE.format(length=worst, cap=INLINE_CAP))

    return None


def check_before(payload):
    tool_name = payload.get("tool_name")
    tool_input = payload.get("tool_input") or {}

    if tool_name in ISSUE_SAVE_TOOLS:
        return check_body(tool_input, "description", ISSUE_CAP, ISSUE_MESSAGE)

    if tool_name in COMMENT_TOOLS:
        return check_body(tool_input, "body", COMMENT_CAP, COMMENT_MESSAGE)

    if tool_name == "Bash":
        return check_command(string_field(tool_input, "command"))

    return None


def decide(payload):
    if (payload.get("hook_event_name") or "PreToolUse") == "PostToolUse":
        return check_saved_issue(payload)

    return check_before(payload)


def main():
    try:
        result = decide(json.load(sys.stdin))
    # Fails open so a parser bug never blocks a call.
    except Exception:  # noqa: BLE001
        result = None

    print(json.dumps(result) if result else "{}")


if __name__ == "__main__":
    main()
