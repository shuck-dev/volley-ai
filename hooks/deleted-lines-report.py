#!/usr/bin/env python3
"""Gives the dispatcher git's list of the lines a memory-keeper's commits deleted.

SubagentStop can only speak to the subagent, so it saves the list and a dispatcher event hands it over.
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

DELETED_LINES = Path(__file__).resolve().parent.parent / "scripts" / "memory" / "deleted-lines.sh"
DEFAULT_BANKS = (
    "/home/josh/gamedev/volley-ai",
    "/home/josh/.claude/projects/-home-josh-gamedev-volley/memory",
)
DELIVERY_EVENTS = ("UserPromptSubmit", "PostToolUse", "Stop")
COMMIT_HASH = re.compile(r"\b[0-9a-f]{7,40}\b")
GIT_TIMEOUT_SECONDS = 20
# Claude Code cuts a hook's context at 10,000 characters.
CONTEXT_LIMIT = 9000


def banks():
    configured = os.environ.get("VOLLEY_MEMORY_BANKS")

    return configured.split(os.pathsep) if configured else list(DEFAULT_BANKS)


def state_directory():
    configured = os.environ.get("VOLLEY_DELETED_LINES_DIR")

    if configured:
        return Path(configured)

    return Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "volley-deleted-lines"


def safe_name(value):
    return re.sub(r"[^A-Za-z0-9_-]", "_", str(value))


def handed_back_report(transcript_path):
    """The last report sent through SubagentHandback, which last_assistant_message leaves out."""
    report = ""

    try:
        with open(transcript_path, encoding="utf-8", errors="replace") as transcript:
            for line in transcript:
                if '"SubagentHandback"' not in line:
                    continue

                content = (json.loads(line).get("message") or {}).get("content") or []

                for block in content:
                    if isinstance(block, dict) and block.get("name") == "SubagentHandback":
                        report = (block.get("input") or {}).get("message") or report
    except (OSError, ValueError, TypeError):
        pass

    return report


def has_commit(repository, commit):
    result = subprocess.run(
        ["git", "-C", repository, "rev-parse", "--verify", "--quiet", commit + "^{commit}"],
        capture_output=True,
        timeout=GIT_TIMEOUT_SECONDS,
        check=False,
    )

    return result.returncode == 0


def deletions_for(report):
    """The script's output for every commit the report names, bank by bank."""
    commits = list(dict.fromkeys(COMMIT_HASH.findall(report)))
    sections = []

    for repository in banks():
        found = [commit for commit in commits if has_commit(repository, commit)]

        if not found:
            continue

        result = subprocess.run(
            [str(DELETED_LINES), repository, *found],
            capture_output=True,
            text=True,
            errors="replace",
            timeout=GIT_TIMEOUT_SECONDS,
            check=False,
        )
        sections.append(result.stdout + result.stderr)

    return "".join(sections)


def save(payload):
    if payload.get("agent_type") != "memory-keeper":
        return

    report = payload.get("last_assistant_message") or ""
    report += "\n" + handed_back_report(payload.get("agent_transcript_path") or "")
    listing = deletions_for(report) or "The report names no commit found in either memory bank.\n"
    directory = state_directory() / safe_name(payload.get("session_id"))
    directory.mkdir(parents=True, exist_ok=True)
    (directory / (safe_name(payload.get("agent_id")) + ".pending")).write_text(listing, encoding="utf-8")


def take_pending(session_id):
    """Every saved list for the session, removed as it is read."""
    directory = state_directory() / safe_name(session_id)
    listings = []

    for path in sorted(directory.glob("*.pending")):
        listings.append(path.read_text(encoding="utf-8"))
        path.unlink()

    return "".join(listings)


def capped(text, session_id):
    if len(text) <= CONTEXT_LIMIT:
        return text

    full = state_directory() / safe_name(session_id) / "full-list.txt"
    full.write_text(text, encoding="utf-8")
    cut = len(text) - CONTEXT_LIMIT

    return f"{text[:CONTEXT_LIMIT]}\n[{cut} more characters. The full list is in {full}]\n"


def deliver(payload, event):
    # A minion's own events carry agent_id, and the list is for the dispatcher.
    if payload.get("agent_id"):
        return

    session_id = payload.get("session_id")
    listing = take_pending(session_id)

    if not listing:
        return

    context = "deleted-lines: git's list of the lines memory-keeper's commits deleted.\n"
    context += capped(listing, session_id)
    print(json.dumps({"hookSpecificOutput": {"hookEventName": event, "additionalContext": context}}))


def main():
    try:
        payload = json.load(sys.stdin)
        event = payload.get("hook_event_name")

        if event == "SubagentStop":
            save(payload)
        elif event in DELIVERY_EVENTS:
            deliver(payload, event)
    # Never blocks, and any output at SubagentStop would keep the minion running.
    except Exception as error:  # noqa: BLE001
        print(f"deleted-lines-report: {error}", file=sys.stderr)


if __name__ == "__main__":
    main()
