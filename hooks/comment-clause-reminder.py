#!/usr/bin/env python3
"""Reminds about a padded comma clause in an added comment line."""

import json
import re
import sys
import traceback

HASH_EXTENSIONS = (".gd", ".py", ".sh")
SLASH_EXTENSIONS = (".js", ".gdshader", ".gdshaderinc")
QUOTED_LINE_LIMIT = 3

QUESTION = (
    "Does the part after the comma give a unit, a limit, a return value, the reason itself, "
    "or what null or an odd value means? If not, stop at the comma."
)

EXEMPT_LINE = re.compile(r"gdlint:|\btodo:", re.IGNORECASE)

# Code, strings and brackets, whose commas start no clause.
ENCLOSED = re.compile(r'\[(code|codeblock)\](.*?)\[/\1\]|`([^`]*)`|("[^"]*")|(\([^()]*\))')

PADDING_OPENER = re.compile(
    r"(with|without|through|from|which|where|while|such as|rather than|so|as|since|because|seen)\b",
    re.IGNORECASE,
)
PARTICIPLE_OPENER = re.compile(
    r"(?!returning\b|doing nothing\b|\w*thing\b)\w{2,}(ing|(?<!e)ed)\b", re.IGNORECASE
)

# In a `#` or `//` comment these open the reason, which is what the comment is for.
REASON_OPENER = re.compile(r"(so|as|since|because)\b", re.IGNORECASE)

# A unit, a number, a limit or an odd value.
EARNED = re.compile(
    r"\d|\b(null|none|inf|empty|unset|zero"
    r"|pixels?|seconds?|milliseconds?|decibels?|radians?|degrees?|coordinates|percent|fraction of|share of"
    r"|at most|at least|up to|never below|never above|no more than|no less than)\b",
    re.IGNORECASE,
)


def without_markers(span):
    """The span's content, its commas removed."""
    content = next(group for group in span.groups()[1:] if group is not None)

    return content.replace(",", "")


def is_padding(clause, is_doc_comment):
    if EARNED.search(clause):
        return False

    if not is_doc_comment and REASON_OPENER.match(clause):
        return False

    return bool(PADDING_OPENER.match(clause) or PARTICIPLE_OPENER.match(clause))


def has_padding(line, marker):
    """Whether a whole-line comment holds a clause to ask about."""

    if not line.startswith(marker) or line.startswith("#!") or EXEMPT_LINE.search(line):
        return False

    prose = ENCLOSED.sub(without_markers, line.lstrip(marker[0]))
    is_doc_comment = line.startswith("##")

    return any(
        is_padding(clause, is_doc_comment)
        for sentence in re.split(r"[.?!](?: |$)", prose)
        for clause in sentence.split(", ")[1:]
    )


def added_lines(payload):
    tool_input = payload["tool_input"]

    if payload["tool_name"] == "Edit":
        before, after = tool_input["old_string"], tool_input["new_string"]
    elif payload["tool_name"] == "Write":
        response = payload.get("tool_response") or {}
        before, after = response.get("originalFile"), tool_input["content"]

        if response.get("type") == "create":
            before = ""

        # Without the old file, every line in it would look added.
        if not isinstance(before, str):
            return []
    else:
        return []

    held = {line.strip() for line in before.splitlines()}

    return [line.strip() for line in after.splitlines() if line.strip() not in held]


def flagged_lines(payload):
    path = payload["tool_input"]["file_path"]

    if path.endswith(HASH_EXTENSIONS):
        marker = "#"
    elif path.endswith(SLASH_EXTENSIONS):
        marker = "//"
    else:
        return []

    flagged = [line for line in added_lines(payload) if has_padding(line, marker)]

    return list(dict.fromkeys(flagged))


def reminder(flagged):
    quoted = "\n".join(flagged[:QUOTED_LINE_LIMIT])
    context = f"comment-clause-reminder:\n{quoted}\n{QUESTION}"
    output = {"hookEventName": "PostToolUse", "additionalContext": context}

    return json.dumps({"hookSpecificOutput": output})


def main():
    try:
        flagged = flagged_lines(json.load(sys.stdin))
    # A crash leaves a trace and lets the edit through.
    except Exception:  # noqa: BLE001
        traceback.print_exc()

        return 0

    if flagged:
        print(reminder(flagged))

    return 0


if __name__ == "__main__":
    sys.exit(main())
