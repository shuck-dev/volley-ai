"""What Josh said on a given day, read from every transcript of the volley project."""

import json
import os
from datetime import UTC, datetime
from pathlib import Path

from brieflib.transcript import josh_messages

PROJECT_TRANSCRIPTS = "/home/josh/.claude/projects/-home-josh-gamedev-volley"


def transcript_paths(current):
    """The project's transcripts, plus the calling session's own when it sits elsewhere."""
    directory = Path(os.environ.get("VOLLEY_TRANSCRIPTS_DIR") or PROJECT_TRANSCRIPTS)
    paths = set(directory.glob("*.jsonl"))

    if current:
        paths.add(Path(current))

    return sorted(path for path in paths if path.is_file())


def first_day(path):
    """The day of the transcript's first timestamped row, or None."""
    with open(path, encoding="utf-8", errors="replace") as transcript:
        for line in transcript:
            if '"timestamp"' not in line:
                continue

            try:
                return str(json.loads(line)["timestamp"])[:10]
            except (ValueError, KeyError, TypeError):
                continue

    return None


def oldest_day(paths):
    return min(filter(None, map(first_day, paths)), default=None)


def may_hold(line, days):
    """A cheap test that skips parsing the rows that hold nothing Josh said on those days."""

    # An answer counts only against the id of the question it was given to.
    if '"AskUserQuestion"' in line:
        return True

    return ('"human"' in line or '"answers"' in line) and any(day in line for day in days)


def rows_of(path, days):
    with open(path, encoding="utf-8", errors="replace") as transcript:
        for line in transcript:
            if not may_hold(line, days):
                continue

            try:
                row = json.loads(line)
            except ValueError:
                continue

            if isinstance(row, dict) and row.get("isSidechain") is not True:
                yield row


def modified_day(path):
    return datetime.fromtimestamp(path.stat().st_mtime, UTC).date()


def said_on(days, paths):
    """Each of the days mapped to the texts Josh sent or answered with on it."""
    said = {day: [] for day in days}
    earliest = min(days)

    for path in paths:
        # A file last written before the day cannot hold it.
        if modified_day(path).isoformat() < earliest:
            continue

        for sent, text in josh_messages(list(rows_of(path, days))):
            day = sent.astimezone(UTC).date().isoformat()

            if day in said:
                said[day].append(text)

    return said
