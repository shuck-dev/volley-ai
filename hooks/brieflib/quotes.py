"""The `Josh, <date or time>[, context]: "<words>"` form a brief quotes Josh in."""

import re
from datetime import UTC, datetime

HEADER = re.compile(
    r"\bJosh,[ \t]*(?P<date>\d{4}-\d{2}-\d{2})"
    r"(?P<clock>[T ]\d\d:\d\d(?::\d\d(?:\.\d+)?)?(?:Z|[+-]\d\d:?\d\d)?)?(?:[ \t]*UTC)?"
    # Context opens with a comma or a bracket, such as `, on PR #12` or ` (in the dialog)`.
    r"(?:[ \t]*[,(][^\"“\n]{0,200}?)?"
    r"[ \t]*:[ \t]*(?:\n[ \t]*)?[\"“]"
)
# A fenced block, or an inline span between runs of backticks.
CODE = re.compile(
    r"^[ \t]*(```|~~~).*?(?:^[ \t]*\1[^\n]*$|\Z)|(`+)[^\n]+?\2",
    re.MULTILINE | re.DOTALL,
)
QUOTE_MARK = re.compile(r"[\"“”]")
BEFORE_AN_OPENING = " \t\n([{="
# Punctuation that ends a sentence after a closing mark, unlike the dot of `".gd"`.
AFTER_A_CLOSING = re.compile(r"[.,;:)]*(?=\s|$)")


def opens_inner_quote(text, position, start):
    """Whether the straight mark here starts a quoted word, going by what sits either side."""
    follows_a_gap = position == start or text[position - 1] in BEFORE_AN_OPENING

    return follows_a_gap and not AFTER_A_CLOSING.match(text, position + 1)


def quote_end(text, start):
    """Where the quote whose words begin at start closes, past any quotes inside it, or None."""
    depth = 0

    for mark in QUOTE_MARK.finditer(text, start):
        position = mark.start()
        opening = mark.group() == "“" or (mark.group() == '"' and opens_inner_quote(text, position, start))

        if opening:
            depth += 1
        elif depth:
            depth -= 1
        else:
            return position

    return None


def utc_date(date, clock):
    """The UTC day of the stamp, which differs from the written one only behind an offset."""

    if not clock:
        return date

    try:
        moment = datetime.fromisoformat(date + "T" + clock[1:])
    except ValueError:
        return date

    if moment.tzinfo is None:
        return date

    return moment.astimezone(UTC).date().isoformat()


def find_quotes(text):
    """Each quote outside code as (date, words). A quote that never closes is left out."""
    code_spans = [match.span() for match in CODE.finditer(text)]
    quotes = []

    for header in HEADER.finditer(text):
        if any(start <= header.start() < end for start, end in code_spans):
            continue

        end = quote_end(text, header.end())

        if end is not None:
            quotes.append((utc_date(header["date"], header["clock"]), text[header.end() : end]))

    return quotes
