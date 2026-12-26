"""The `Josh, <timestamp>: "<words>"` form a brief quotes Josh in."""

import re

HEADER = re.compile(
    r"\bJosh,[ \t]*(?P<stamp>\d[0-9TtZz:.+\- ]{3,34}?)(?:[ \t]*UTC)?[ \t]*:[ \t]*[\"“]"
)
CLOSING = re.compile(r"[\"”]")
# A quote used as a whole item ends its line.
ITEM = re.compile(HEADER.pattern + r".*?[\"”][ \t]*[.,;]?[ \t]*(?=\n|$)", re.DOTALL)


def find_quotes(text):
    """Each quote as (stamp, candidates), one candidate per mark that could close it."""
    headers = list(HEADER.finditer(text))
    quotes = []

    for position, header in enumerate(headers):
        end = headers[position + 1].start() if position + 1 < len(headers) else len(text)
        body = text[header.end() : end]
        candidates = [body[: mark.start()] for mark in CLOSING.finditer(body)]
        quotes.append((header.group("stamp").strip(), candidates or [body]))

    return quotes
