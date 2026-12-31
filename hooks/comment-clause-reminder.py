#!/usr/bin/env python3
"""Reminds about a clause after a comma in a comment line an Edit or Write added; never blocks."""

import json
import re
import sys

HASH_EXTENSIONS = (".gd", ".py", ".sh")
SLASH_EXTENSIONS = (".js", ".gdshader", ".gdshaderinc")
QUOTED_LINE_LIMIT = 3

QUESTION = (
    "Does the part after the comma give a unit, a limit, a return value, "
    "or what null or an odd value means? If not, stop at the comma."
)

EXEMPT_LINE = re.compile(r"gdlint:|\btodo:", re.IGNORECASE)

# Each of these holds commas that do not start a clause.
NOT_PROSE = (
    re.compile(r"`[^`]*`"),
    re.compile(r"\[(code|codeblock)\].*?\[/\1\]"),
    re.compile(r"\[[^\]]*\]"),
    re.compile(r'"[^"]*"'),
    re.compile(r"(?<!\w)'[^']*'(?!\w)"),
    re.compile(r"\([^()]*\)"),
)

# A sentence opening on one of these has its main clause after the first comma.
INTRODUCTIONS = set(
    "after although as at because before for from here if in on once otherwise so "
    "to unless until when whenever where while with without".split()
)

# A word that starts a clause, so the words after the comma are not a list item.
CLAUSE_OPENERS = set(
    "and as at but by each even for from if in like not one or past rather since so "
    "then though unless until when where which while who with without".split()
)

# A list item is at most three words with another item after it.
LIST_ITEM = re.compile(r"(?P<first>[\w'-]+)(?: [\w'-]+){0,2}(?=, | and | or )")

ISSUE_REFERENCE = re.compile(r"(see )?[\w./-]*#\d+[.)]?", re.IGNORECASE)

# NOT_PROSE leaves "_" where a code span or BBCode tag stood.
LONE_REFERENCE = re.compile(r"_[.?!]?")

# Words that show the clause gives a unit, a limit, a return value or what an odd value means.
WANTED = (
    re.compile(r"(?<![\w.])(null|none|nothing|empty|zero|-?\d+) (for|if|when|without|before|until)\b"),
    re.compile(r"\bor (null|-\d+)\b"),
    re.compile(r"^(empty|null|zero) "),
    re.compile(r"\bin ([\w-]+ )?(pixels|seconds|milliseconds|decibels|radians|degrees|coordinates)\b"),
    re.compile(r"\b(as a )?fraction of\b"),
    re.compile(r"\bfrom (zero\b|-?\d)"),
    re.compile(r"\b(at (most|least)|never (below|above))\b"),
    re.compile(r"\breturn(s|ing)? (whether|true|false|null)\b"),
)

# In a "Returns ..." sentence, a clause opening this way gives another return value.
OTHER_RETURN = ("or ", "else ", "_ ")


def prose_of(comment):
    for pattern in NOT_PROSE:
        comment = pattern.sub("_", comment)

    return comment


def starts_list_item(tail):
    item = LIST_ITEM.match(tail)

    if not item:
        return False

    first_word = item["first"].lower()

    return first_word not in CLAUSE_OPENERS and not first_word.endswith("ing")


def clause_tails(sentence):
    """The text after each comma that starts a clause."""
    pieces = sentence.split(", ")
    introduced = pieces[0].split(" ")[0].lower() in INTRODUCTIONS
    in_list = False

    for index in range(1, len(pieces)):
        tail = ", ".join(pieces[index:])

        if index == 1 and introduced:
            continue

        if starts_list_item(tail):
            in_list = True
            continue

        if in_list and tail.startswith(("and ", "or ")):
            continue

        yield tail


def has_unexplained_clause(comment):
    if EXEMPT_LINE.search(comment):
        return False

    for sentence in re.split(r"(?<=[.?!]) +", prose_of(comment)):
        for tail in clause_tails(sentence):
            if ISSUE_REFERENCE.fullmatch(tail) or LONE_REFERENCE.fullmatch(tail):
                continue

            if sentence.startswith("Returns ") and tail.startswith(OTHER_RETURN):
                continue

            if not any(pattern.search(tail.lower()) for pattern in WANTED):
                return True

    return False


def comment_text(line, marker):
    """The words of a whole-line comment, or an empty string for any other line."""

    if not line.startswith(marker) or line.startswith("#!"):
        return ""

    return line.lstrip(marker[0]).strip()


def added_lines(payload):
    tool_input = payload["tool_input"]

    if payload["tool_name"] == "Edit":
        before, after = tool_input["old_string"], tool_input["new_string"]
    elif payload["tool_name"] == "Write":
        response = payload.get("tool_response") or {}
        before, after = response.get("originalFile") or "", tool_input["content"]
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

    flagged = [line for line in added_lines(payload) if has_unexplained_clause(comment_text(line, marker))]

    return list(dict.fromkeys(flagged))


def main():
    flagged = flagged_lines(json.load(sys.stdin))

    if not flagged:
        return

    quoted = "\n".join(flagged[:QUOTED_LINE_LIMIT])
    context = f"comment-clause-reminder:\n{quoted}\n{QUESTION}"
    output = {"hookEventName": "PostToolUse", "additionalContext": context}
    print(json.dumps({"hookSpecificOutput": output}))


if __name__ == "__main__":
    # A reminder that fails must never get in the way of the edit.
    try:
        main()
    except Exception:  # noqa: BLE001
        sys.exit(0)
