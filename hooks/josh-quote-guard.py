#!/usr/bin/env python3
"""Denies a brief quoting words that no message from Josh on that date holds."""

from brieflib.answer import run_guard
from brieflib.history import oldest_day, said_on, transcript_paths
from brieflib.matching import closest, holds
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
    """Each quote no message holds, as (day, words, that day's messages)."""
    said = said_on({day for day, _ in quotes}, paths)
    collapsed = {day: [collapse_whitespace(text) for text in texts] for day, texts in said.items()}

    return [
        (day, collapse_whitespace(words), collapsed[day])
        for day, words in quotes
        if not any(holds(text, collapse_whitespace(words)) for text in collapsed[day])
    ]


def report(day, words, messages):
    missing = f'No message from Josh on {day} contains "{words[:80]}".'

    if not messages:
        return f"{missing} He sent nothing that day."

    suggestion = closest(words, messages)

    if not suggestion:
        return f"{missing} Nothing he sent that day is close to it."

    return f'{missing} The closest he sent that day, to paste:\nJosh, {day}: "{suggestion}"'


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

    listed = "\n".join(report(*miss) for miss in misses)

    return f"josh-quote-guard: quote his words exactly.\n{listed}"


if __name__ == "__main__":
    run_guard(reason_for)
