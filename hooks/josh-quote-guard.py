#!/usr/bin/env python3
"""Denies a brief quoting words that no message from Josh on that date holds."""

from brieflib.answer import run_guard
from brieflib.history import oldest_day, said_on, transcript_paths
from brieflib.quotes import find_quotes

BRIEF_FIELDS = {"Agent": "prompt", "SendMessage": "message"}


def collapse_whitespace(text):
    return " ".join(text.split())


def checkable_quotes(quotes, paths):
    """The quotes dated no earlier than the oldest transcript, since older words cannot be looked up."""
    oldest = oldest_day(paths)

    if not oldest:
        return []

    return [(day, words) for day, words in quotes if day >= oldest and words.strip()]


def unmatched(quotes, paths):
    said = said_on({day for day, _ in quotes}, paths)
    collapsed = {day: [collapse_whitespace(text) for text in texts] for day, texts in said.items()}

    return [
        (day, collapse_whitespace(words))
        for day, words in quotes
        if not any(collapse_whitespace(words) in text for text in collapsed[day])
    ]


def reason_for(payload):
    field = BRIEF_FIELDS.get(payload.get("tool_name"))
    brief = (payload.get("tool_input") or {}).get(field) if field else None

    if not isinstance(brief, str):
        return None

    quotes = find_quotes(brief)

    if not quotes:
        return None

    paths = transcript_paths(payload.get("transcript_path"))
    quotes = checkable_quotes(quotes, paths)

    if not quotes:
        return None

    misses = unmatched(quotes, paths)

    if not misses:
        return None

    listed = " ".join(f'No message from Josh on {day} contains "{words[:80]}".' for day, words in misses)

    return f"josh-quote-guard: {listed} Quote his words exactly, or write them as your own."


if __name__ == "__main__":
    run_guard(reason_for)
