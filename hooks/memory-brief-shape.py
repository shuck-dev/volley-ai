#!/usr/bin/env python3
"""Denies a memory-keeper brief that does not keep Josh's words apart from the dispatcher's own."""

import re

from brieflib.answer import run_guard
from brieflib.quotes import ITEM

LEAD = r"^[ \t]*(?:[#>*_-]+[ \t]*)?\**"
JOSH_HEADER = re.compile(LEAD + r"Josh['’]s words\**[ \t]*:\**", re.MULTILINE)
MINE_HEADER = re.compile(LEAD + r"Mine\**(?:[ \t]*\([^)\n]*\))?[ \t]*:\**", re.MULTILINE)
BULLETS = re.compile(r"^[ \t]*(?:[-*>][ \t]*|\d+\.[ \t]*)?", re.MULTILINE)

SHAPE = """A memory-keeper brief takes this shape:
Josh's words:
- Josh, <timestamp>: "<his whole message>"
Mine:
<your additions>
Write `Josh's words: none` when you quote nothing."""


def holds_only_quotes(part):
    """Whether the part is one or more quotes and nothing else, or the word none."""
    rest, quote_count = ITEM.subn("", part)
    rest = BULLETS.sub("", rest).strip()

    if quote_count:
        return not rest

    return rest.lower().rstrip(".") in ("none", '"none"')


def shape_problem(brief):
    josh = JOSH_HEADER.search(brief)

    if not josh:
        return "no `Josh's words:` part."

    mine = MINE_HEADER.search(brief, josh.end())

    if not mine:
        return "no `Mine:` part after `Josh's words:`."

    if not brief[mine.end() :].strip():
        return "the `Mine:` part is empty."

    if not holds_only_quotes(brief[josh.end() : mine.start()]):
        return "the `Josh's words:` part holds something other than verbatim quotes or none."

    return None


def reason_for(payload):
    launch = payload.get("tool_input") or {}

    if payload.get("tool_name") != "Agent" or launch.get("subagent_type") != "memory-keeper":
        return None

    brief = launch.get("prompt")

    if not isinstance(brief, str):
        return None

    problem = shape_problem(brief)

    return f"memory-brief-shape: {problem}\n{SHAPE}" if problem else None


if __name__ == "__main__":
    run_guard(reason_for)
