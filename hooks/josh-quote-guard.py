#!/usr/bin/env python3
"""Denies a brief that says Josh approved or said something without a quote the transcript bears out."""

import re
from datetime import UTC, datetime

from brieflib.answer import run_guard
from brieflib.quotes import find_quotes
from brieflib.transcript import josh_messages, last_question_time, load_rows

BRIEF_FIELDS = {"Agent": "prompt", "SendMessage": "message"}

ADVERBS = r"(?:[ \t]+(?:has|had|also|already|just|then|explicitly))*[ \t]+"
# "When Josh says bubble X" states a rule, so a condition before the present tense passes.
UNCONDITIONAL = "".join(
    rf"(?<!{word} )" for word in ("when", "if", "once", "until", "unless", "whether", "before", "after")
)
ASSENT = r"[ \t]*:?[ \t]*[\"'“]?(?:yes|y|ok|okay|go ahead|do it)(?![\w'])"


def patterns(*sources):
    return [re.compile(source, re.IGNORECASE) for source in sources]


APPROVALS = patterns(
    r"\bJosh" + ADVERBS + r"(?:approved|agreed|confirmed|okayed|OK['’]d|signed off)\b",
    r"\bJosh" + ADVERBS + r"gave[ \t]+(?:(?:the|his)[ \t]+)?(?:ok|okay|go-ahead|approval)\b",
    r"\bJosh" + ADVERBS + r"(?:said|answered|replied)" + ASSENT,
    UNCONDITIONAL + r"\bJosh" + ADVERBS + r"(?:approves|agrees|confirms)\b",
    UNCONDITIONAL + r"\bJosh" + ADVERBS + r"says" + ASSENT,
    r"\b(?:approved|agreed|confirmed)[ \t]+by[ \t]+Josh\b",
    r"\bwith[ \t]+Josh['’]s[ \t]+(?:approval|agreement|go-ahead)\b",
)
SAYINGS = patterns(
    r"\bJosh" + ADVERBS + r"said\b",
    UNCONDITIONAL + r"\bJosh" + ADVERBS + r"says\b",
)
# A date with no time is history carried from rule text, and this session cannot check it.
DATE_ONLY = re.compile(r"\d{4}-\d{2}-\d{2}")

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


def times_said(candidates, messages):
    wanted = {words(candidate) for candidate in candidates}

    return [sent for sent, text in messages if words(text) in wanted]


def quote_problem(stamp, candidates, messages):
    """Why a timestamped quote is not one of Josh's messages, or None when it is."""
    said = times_said(candidates, messages)
    shown = words(candidates[0])[:80]

    if not said:
        return f'no message from Josh in this session reads exactly "{shown}". Quote a whole message.'

    if not any(stamp_matches(stamp, sent) for sent in said):
        times = ", ".join(stamp_text(sent) for sent in said[-3:])

        return f'"{shown}" was not sent at {stamp}. Josh sent it at {times}.'

    return None


def approval_problem(claim, quotes, messages, asked):
    """Why no quote backs the approval, or None when one was sent after the last question."""

    if not quotes:
        return (
            f'the brief says "{claim}" and a date-only quote cannot back that. '
            "Quote him with the time, from this session."
        )

    for stamp, candidates in quotes:
        said = times_said(candidates, messages)

        if any(stamp_matches(stamp, sent) and (asked is None or sent > asked) for sent in said):
            return None

    return (
        f'the brief says "{claim}" but no quote was sent after your last question to him, '
        f"at {stamp_text(asked)}."
    )


def first_claim(claims, brief):
    for pattern in claims:
        match = pattern.search(brief)

        if match:
            return match.group(0)

    return None


def reason_for(payload):
    field = BRIEF_FIELDS.get(payload.get("tool_name"))
    brief = (payload.get("tool_input") or {}).get(field) if field else None

    if not isinstance(brief, str):
        return None

    quotes = find_quotes(brief)
    approval = first_claim(APPROVALS, brief)

    if not quotes:
        claim = approval or first_claim(SAYINGS, brief)

        if not claim:
            return None

        return f'josh-quote-guard: the brief says "{claim}" with no quote. Add {FORM}, or state it as your own.'

    timed = [(stamp, candidates) for stamp, candidates in quotes if not DATE_ONLY.fullmatch(stamp)]

    if not timed and not approval:
        return None

    rows = load_rows(payload["transcript_path"])
    messages = josh_messages(rows)
    problems = [quote_problem(stamp, candidates, messages) for stamp, candidates in timed]
    problems = [problem for problem in problems if problem]

    if approval and not problems:
        problem = approval_problem(approval, timed, messages, last_question_time(rows))
        problems = [problem] if problem else []

    return "josh-quote-guard: " + " ".join(problems) if problems else None


if __name__ == "__main__":
    run_guard(reason_for)
