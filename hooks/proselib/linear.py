"""Reads the title and description a Linear issue save would write, taking only the added lines of a patch."""

import re

from proselib.markdown import FENCE

SAVE_TOOLS = ("mcp__linear__save_issue", "mcp__linear__CreateIssue", "mcp__linear__UpdateIssue")
HUNK_HEADER = re.compile(r"^(?:@@|\*\*\*).*$", re.MULTILINE)


def patch_texts(patch):
    """Yields each hunk as it will read, with the numbers of its added lines."""

    for hunk in HUNK_HEADER.split(patch):
        lines = []
        added = set()

        for line in hunk.split("\n"):
            if line.startswith("-"):
                continue

            if line.startswith("+"):
                added.add(len(lines))

            lines.append(line[1:])

        # An odd count means the hunk starts or ends inside a code fence, so code and prose cannot be told apart.
        if added and sum(bool(FENCE.match(line)) for line in lines) % 2 == 0:
            yield "\n".join(lines), added


def issue_texts(tool_input):
    """Yields (field, text, lines) triples, where lines limits the check and None means all of them."""
    title = tool_input.get("title")
    description = tool_input.get("description")

    if isinstance(title, str):
        yield "title", title, None

    if isinstance(description, str):
        yield "description", description, None

    for operation in description if isinstance(description, list) else []:
        if not isinstance(operation, dict) or not isinstance(operation.get("value"), str):
            continue

        if operation.get("type") == "replace":
            yield "description", operation["value"], None
        elif operation.get("type") == "patch":
            for text, added in patch_texts(operation["value"]):
                yield "description", text, added
