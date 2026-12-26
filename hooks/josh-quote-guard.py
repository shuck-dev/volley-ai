#!/usr/bin/env python3
"""Denies a brief that says Josh approved or said something without a quote the transcript bears out."""

import re
from datetime import UTC, datetime

from brieflib.answer import run_guard
from brieflib.quotes import find_quotes
from brieflib.transcript import josh_messages, last_question_time, load_rows

BRIEF_FIELDS = {"Agent": "prompt", "SendMessage": "message"}

ADVERBS = r"(?:[ \t]+(?:has|had|also|already|just|then|explicitly))*[ \t]+"
CLAIMS = [
    re.compile(pattern, re.IGNORECASE)
    for pattern in (
        r"\bJosh" + ADVERBS + r"(?:approved|agreed|said)\b",
        # "When Josh says bubble X" states a rule, so a condition before the present tense passes.
        r"(?<!when )(?<!if )(?<!once )(?<!until )(?<!unless )(?<!whether )(?<!before )(?<!after )"
        r"\bJosh" + ADVERBS + r"(?:says|approves|agrees)\b",
        r"\b(?:approved|agreed)[ \t]+by[ \t]+Josh\b",
        r"\bwith[ \t]+Josh['’]s[ \t]+(?:approval|agreement)\b",
    )
]

FORM = 'Josh, <timestamp>: "<his whole message>"'


def words(text):
    return " ".join(text.split())


def stamp_text(moment):
    return moment.astimezone(UTC).strftime("%Y-%m-%dT%H:%M:%SZ")


def stamp_matches(stamp, sent):
    """Whether the stamp names the minute, or the second when it gives one, that Josh sent at."""
    written = stamp.upper().replace(" ", "T", 1)

    if "T" not in written:
        return False

    try:
        claimed = datetime.fromisoformat(written)
    except ValueError:
        return False

    if claimed.tzinfo is None:
        claimed = claimed.replace(tzinfo=UTC)

    has_seconds = re.search(r"T\d\d:\d\d:\d\d", written) is not None
    sent = sent.astimezone(UTC).replace(microsecond=0)

    if not has_seconds:
        sent = sent.replace(second=0)

    return claimed.replace(microsecond=0) == sent


def quote_problem(stamp, candidates, messages, asked):
    """Why the quote does not hold up, or None when it does."""
    wanted = {words(candidate) for candidate in candidates}
    said = [sent for sent, text in messages if words(text) in wanted]
    shown = words(candidates[0])[:80]

    if not said:
        return f'no message from Josh in this session reads exactly "{shown}". Quote a whole message.'

    fresh = [sent for sent in said if asked is None or sent > asked]

    if not fresh:
        return (
            f'"{shown}" was sent at {stamp_text(said[-1])}, before your last question to him at '
            f"{stamp_text(asked)}. It does not answer that question."
        )

    if not any(stamp_matches(stamp, sent) for sent in fresh):
        times = ", ".join(stamp_text(sent) for sent in fresh[-3:])

        return f'"{shown}" was not sent at {stamp}. Josh sent it at {times}.'

    return None


def reason_for(payload):
    field = BRIEF_FIELDS.get(payload.get("tool_name"))
    brief = (payload.get("tool_input") or {}).get(field) if field else None

    if not isinstance(brief, str):
        return None

    quotes = find_quotes(brief)
    claim = next((match for match in (pattern.search(brief) for pattern in CLAIMS) if match), None)

    if not quotes:
        if not claim:
            return None

        return (
            f'josh-quote-guard: the brief says "{claim.group(0)}" with no quote. Add {FORM}, '
            "or state it as your own."
        )

    rows = load_rows(payload["transcript_path"])
    messages = josh_messages(rows)
    asked = last_question_time(rows)
    problems = [quote_problem(stamp, candidates, messages, asked) for stamp, candidates in quotes]
    problems = [problem for problem in problems if problem]

    return "josh-quote-guard: " + " ".join(problems) if problems else None


if __name__ == "__main__":
    run_guard(reason_for)
