#!/usr/bin/env python3
"""Caps on Linear bodies and their criteria, PR bodies, synthesis verdicts and inline comments.
An UpdateIssue patch reads the saved description back from Linear when LINEAR_API_KEY is set.
"""

import importlib.util
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from guardlib.gh_bodies import REVIEW_WORKFLOW, pr_bodies, review_bodies

ISSUE_CAP = 600
CRITERIA_CAP = 4
COMMENT_CAP = 300
SYNTH_CAP = 300
INLINE_CAP = 300
PR_CAP = 800

LINEAR_ISSUE_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "linear-issue.py")
DESCRIPTION_QUERY = "query($id: String!) { issue(id: $id) { description } }"

COMMENT_TOOLS = (
    "mcp__linear__save_comment",
    "mcp__linear__PostComment",
    "mcp__linear__EditComment",
)

ISSUE_MESSAGE = (
    "Issue body is {length} chars; the cap is {cap}. Cut the body to the ask and its criteria; "
    "genuine design depth goes in the linked doc or a Linear document, and build details drop. "
    "Never move cut text into a comment or a second issue."
)
CRITERIA_WAY_OUT = (
    "Merge criteria that describe one behaviour first; "
    "if the work is really two pieces, give each its own issue and criteria."
)
CRITERIA_MESSAGE = "Issue body has {count} acceptance criteria; the limit is {cap}. " + CRITERIA_WAY_OUT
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
PR_MESSAGE = (
    "PR body is {length} chars; the cap is {cap}. "
    "Cut the notes first, then the bullets, and move reasons into the doc or the code."
)
SAVED_MESSAGE = (
    "The saved issue body is now {length} chars; the cap is {cap}, and a patch is bound by it too. "
    "The edit already landed: cut the body back to {cap} now with a save that sends the full description. "
    "Never move cut text into a comment or a second issue."
)

SAVED_CRITERIA_MESSAGE = (
    "The saved issue body now has {count} acceptance criteria; the limit is {cap}. "
    "The edit already landed: save the full description again within the limit. " + CRITERIA_WAY_OUT
)

SECTION_BOUNDARY = re.compile(r"#{1,6}[ \t]|(?:<u>)?(\*\*|__)(?:(?!\1).)+\1:?(?:</u>)?:?[ \t]*$")
CRITERIA_TITLE = re.compile(
    r"(?:#{1,6}[ \t]+)?(?:<u>)?(?:\*\*|__)?acceptance criteria:?(?:\*\*|__)?:?(?:</u>)?:?[ \t]*",
    re.IGNORECASE,
)
LIST_ITEM = re.compile(r"(?:[-*]|\d+[.)]) ")
PULL_COMMENT_PATH = re.compile(r"pulls/[^ \n]*/(reviews|comments)")
INLINE_BODY = re.compile(r'"body"[^\S\n]*:[^\S\n]*"((?:[^"\\\n]|\\.)*)"')
# A PR we did not write keeps its own body below this line, under our fixes.
PR_SEPARATOR = re.compile(r"^---[ \t]*$", re.MULTILINE)


def load_linear_issue():
    spec = importlib.util.spec_from_file_location("linear_issue", LINEAR_ISSUE_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)

    return module


linear = load_linear_issue()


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
    """The first description found in the response or its JSON text blocks."""

    for description in descriptions_in(response):
        return description

    for parsed in parsed_json_strings(response):
        for description in descriptions_in(parsed):
            return description

    return ""


def description_operations(container):
    """The update's description operations, or an empty list when the description is a string."""
    description = container.get("description")

    if not isinstance(description, list):
        return []

    return [operation for operation in description if isinstance(operation, dict)]


def full_bodies(container):
    """The full description string or the value of each replace operation in the call."""
    description = container.get("description")

    if isinstance(description, str):
        return [description]

    return [
        operation["value"]
        for operation in description_operations(container)
        if operation.get("type") == "replace" and isinstance(operation.get("value"), str)
    ]


def count_criteria(body):
    """Unindented bullets and numbered items under an "Acceptance criteria" title line."""
    count = 0
    inside = False

    for line in body.splitlines():
        if CRITERIA_TITLE.fullmatch(line):
            inside = True
        elif SECTION_BOUNDARY.match(line):
            inside = False
        elif inside and LIST_ITEM.match(line):
            count += 1

    return count


def limit_problems(length, criteria_count, length_message, criteria_message):
    """One message naming each limit broken, or an empty string."""
    problems = []

    if length > ISSUE_CAP:
        problems.append(length_message.format(length=length, cap=ISSUE_CAP))

    if criteria_count > CRITERIA_CAP:
        problems.append(criteria_message.format(count=criteria_count, cap=CRITERIA_CAP))

    return " ".join(problems)


def is_present(value):
    """jq's `//` treats null and false as absent."""

    return value is not None and value is not False


def edits_body(tool_input):
    """Only a body edit (description or patch) is measured, so a state-only save passes."""

    return is_present(tool_input.get("description")) or tool_input.get("patch") is not None


def needs_read_back(tool_input):
    """A patch leaves no full body in the input, so the saved description must be read back."""

    if isinstance(tool_input.get("description"), str):
        return False

    patched = any(operation.get("type") == "patch" for operation in description_operations(tool_input))

    return patched or tool_input.get("patch") is not None


def read_description(identifier):
    """The issue's saved description read from Linear, or empty when it cannot be read."""

    if not os.environ.get("LINEAR_API_KEY") or not identifier:
        print("caps: the saved issue body was not read back (no LINEAR_API_KEY or no issue id), so a patch is unchecked.", file=sys.stderr)

        return ""

    try:
        data = linear.graphql(DESCRIPTION_QUERY, {"id": identifier})
    except linear.GraphQLError:
        print("caps: the read-back of the saved issue body failed, so a patch is unchecked.", file=sys.stderr)

        return ""

    issue = data.get("issue")
    description = issue.get("description") if isinstance(issue, dict) else None

    if not isinstance(description, str):
        print("caps: the read-back of the saved issue body failed, so a patch is unchecked.", file=sys.stderr)

        return ""

    return description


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
    if not linear.is_issue_save_tool(payload.get("tool_name")):
        return None

    tool_input = payload.get("tool_input") or {}

    if not edits_body(tool_input):
        return None

    saved = saved_description(payload.get("tool_response"))

    # A patch-only edit through the new tools has no body in its input and none in its response.
    if not saved and payload["tool_name"] != "mcp__linear__save_issue" and needs_read_back(tool_input):
        saved = read_description(linear.issue_id_of(tool_input))

    reason = limit_problems(len(saved), count_criteria(saved), SAVED_MESSAGE, SAVED_CRITERIA_MESSAGE)

    return block(reason) if reason else None


def check_body(tool_input, field, cap, message):
    body = string_field(tool_input, field)

    if len(body) > cap:
        return deny(message.format(length=len(body), cap=cap))

    return None


def check_description(container):
    bodies = full_bodies(container)
    length = max((len(body) for body in bodies), default=0)
    criteria_count = max((count_criteria(body) for body in bodies), default=0)
    reason = limit_problems(length, criteria_count, ISSUE_MESSAGE, CRITERIA_MESSAGE)

    return deny(reason) if reason else None


def length_above_separator(body):
    return len(PR_SEPARATOR.split(body, maxsplit=1)[0].rstrip())


def check_pr_body(command, directory):
    bodies = pr_bodies(command, directory)

    if None in bodies:
        print("caps: a PR body could not be read, so it went unchecked.", file=sys.stderr)

    length = max((length_above_separator(body) for body in bodies if body is not None), default=0)

    return deny(PR_MESSAGE.format(length=length, cap=PR_CAP)) if length > PR_CAP else None


def check_review_body(command, directory):
    if REVIEW_WORKFLOW not in command:
        return None

    bodies = review_bodies(command, directory)

    if None in bodies:
        print("caps: a synthesis body could not be read, so it went unchecked.", file=sys.stderr)

    length = max((len(body) for body in bodies if body is not None), default=0)

    return deny(SYNTH_MESSAGE.format(length=length, cap=SYNTH_CAP)) if length > SYNTH_CAP else None


def check_inline_comments(command):
    # The inline cap counts the worst body value of a POST to pulls/.../{reviews,comments}.
    if PULL_COMMENT_PATH.search(command) and "POST" in command:
        worst = max((len(body) for body in INLINE_BODY.findall(command)), default=0)

        if worst > INLINE_CAP:
            return deny(INLINE_MESSAGE.format(length=worst, cap=INLINE_CAP))

    return None


def check_command(command, directory):
    return (
        check_review_body(command, directory)
        or check_inline_comments(command)
        or check_pr_body(command, directory)
    )


def check_before(payload):
    tool_name = payload.get("tool_name")
    tool_input = payload.get("tool_input") or {}

    if linear.is_issue_save_tool(tool_name):
        return check_description(tool_input)

    if tool_name in COMMENT_TOOLS:
        return check_body(tool_input, "body", COMMENT_CAP, COMMENT_MESSAGE)

    if tool_name == "Bash":
        return check_command(string_field(tool_input, "command"), string_field(payload, "cwd"))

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
