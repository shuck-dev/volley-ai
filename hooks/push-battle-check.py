#!/usr/bin/env python3
"""Blocks the stop once when tooling this session pushed to volley-ai or office has no reviewer."""

import importlib.util
import itertools
import json
import os
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from guardlib.git_facts import runs_git
from guardlib.shell_runs import SCANNER, runs_of

REPOSITORIES = ("/home/josh/gamedev/volley-ai", "/home/josh/gamedev/office")
# A memory-reviewer reads prose, so it covers the first folders and never the second.
PROSE_TOOLING = ("skills", "agents", "minions")
CODE_TOOLING = ("hooks", "plugins", "scripts")
PROSE_REVIEWERS = {"memory-reviewer"}
# A push may land this long after its command, once commit hooks in the same line have run.
PUSH_WINDOW_SECONDS = 15 * 60
# A hash with any `~N` or `^` suffixes, as in `abc1234~1..def5678`.
REVISION = r"([0-9a-f]{7,40}(?:[~^][0-9]*)*)"
COMMIT_RANGE = re.compile(rf"\b{REVISION}`?(?:\.\.\.?|\s+to\s+)`?{REVISION}(?![0-9A-Za-z])")
# A suffixed hash names another commit, so it counts only through a range.
COMMIT_HASH = re.compile(r"\b[0-9a-f]{7,40}\b(?![~^])")
GIT_TIMEOUT_SECONDS = 10
GIT_VARIABLES = ("GIT_DIR", "GIT_INDEX_FILE", "GIT_WORK_TREE", "GIT_PREFIX")


def load_battle_check():
    """battle-check.py's transcript readers and reviewer list, loaded by path for its hyphen."""
    path = Path(__file__).resolve().parent / "battle-check.py"
    specification = importlib.util.spec_from_file_location("battle_check", path)
    module = importlib.util.module_from_spec(specification)
    specification.loader.exec_module(module)

    return module


def git(repository, *arguments):
    """The command's stdout, or empty when git refuses, as for a missing repository."""
    environment = {name: value for name, value in os.environ.items() if name not in GIT_VARIABLES}
    result = subprocess.run(
        ["git", "-C", repository, *arguments],
        capture_output=True,
        text=True,
        errors="replace",
        env=environment,
        timeout=GIT_TIMEOUT_SECONDS,
        check=False,
    )

    return result.stdout if result.returncode == 0 else ""


def runs_a_push(command):
    """Whether a `git push` runs, so `git stash push` and a quoted mention do not count."""
    runs, _ = runs_of(SCANNER, command)

    return any(runs_git(run, "push") for run in runs)


def push_times_in(path):
    """When each `git push` command in one transcript was issued, as epoch seconds."""
    times = []

    with open(path, encoding="utf-8", errors="replace") as transcript:
        for line in transcript:
            if "push" not in line:
                continue

            try:
                row = json.loads(line)
                blocks = row["message"]["content"]
                sent = datetime.fromisoformat(row["timestamp"]).timestamp()
                commands = [block["input"]["command"] for block in blocks if block.get("name") == "Bash"]
            except (ValueError, KeyError, TypeError, AttributeError):
                continue

            if any(runs_a_push(command) for command in commands):
                times.append(sent)

    return times


def session_push_times(transcript_path):
    """The pushes of the session and of every minion it launched."""
    main = Path(transcript_path)
    transcripts = [main, *main.with_suffix("").glob("subagents/*.jsonl")]

    return [sent for path in transcripts for sent in push_times_in(path)]


def pushed_ranges(repository, push_times):
    """Each (old, new) that origin/main moved by a push from here, at the time of a session push."""
    log = git(repository, "log", "-g", "--date=unix", "--format=%H%x09%gd%x09%gs", "origin/main", "--")
    entries = [line.split("\t") for line in log.splitlines()]

    for (new, selector, subject), (old, _, _) in itertools.pairwise(entries):
        moved_at = int(selector.partition("@{")[2].rstrip("}"))
        ours = any(0 <= moved_at - sent <= PUSH_WINDOW_SECONDS for sent in push_times)

        if ours and subject == "update by push":
            yield old, new


def pushed_tooling(repository, push_times, folders):
    """The full hashes of the session's pushed commits that touch one of the folders."""
    commits = []

    for old, new in pushed_ranges(repository, push_times):
        commits += git(repository, "log", "--format=%H", f"{old}..{new}", "--", *folders).split()

    return commits


def named_commits(repository, briefs):
    """What the reviewer briefs name: hashes as written, and every commit inside a named range."""
    named = set(COMMIT_HASH.findall(briefs))

    for old, new in COMMIT_RANGE.findall(briefs):
        named.update(git(repository, "rev-list", f"{old}..{new}", "--").split())

    return tuple(named)


def unreviewed(push_times, code_briefs, prose_briefs):
    """Each unnamed commit as <repository folder>@<short hash>."""
    configured = os.environ.get("VOLLEY_BATTLE_REPOSITORIES")
    repositories = configured.split(os.pathsep) if configured else REPOSITORIES
    missing = []

    for repository in repositories:
        commits = pushed_tooling(repository, push_times, PROSE_TOOLING + CODE_TOOLING)

        if not commits:
            continue

        code_commits = set(pushed_tooling(repository, push_times, CODE_TOOLING))
        code_named = named_commits(repository, code_briefs)
        prose_named = named_commits(repository, prose_briefs)
        folder = Path(repository).name

        for commit in commits:
            prose_reviewed = commit not in code_commits and commit.startswith(prose_named)

            if not (commit.startswith(code_named) or prose_reviewed):
                missing.append(f"{folder}@{commit[:7]}")

    return sorted(set(missing))


def block_reason(payload):
    transcript_path = payload["transcript_path"]
    push_times = session_push_times(transcript_path)

    if not push_times:
        return None

    battle_check = load_battle_check()
    rows = battle_check.load_rows(transcript_path)
    uses = battle_check.tool_uses(rows)
    results = battle_check.tool_results(rows)

    def briefs_to(reviewers):
        dispatches = battle_check.find_reviewer_dispatches(uses, results, reviewers)

        return " ".join(dispatch["brief"] for dispatch in dispatches)

    missing = unreviewed(push_times, briefs_to(battle_check.REVIEWERS), briefs_to(PROSE_REVIEWERS))
    stamps = os.environ.get("VOLLEY_BATTLE_STAMPS") or os.path.join(
        os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "volley-battle-check"
    )
    pending = battle_check.claim_stamps(stamps, payload.get("session_id") or "unknown", missing)

    if not pending:
        return None

    return (
        f"push-battle-check: pushed with no reviewer brief naming them: {', '.join(pending)}. "
        "Load the battle skill and send the path-matched reviewer, naming these commits or their range as `old..new` with full hashes."
    )


def main():
    try:
        reason = block_reason(json.load(sys.stdin))
    # Fails open so a malformed row or a git fault never blocks a stop.
    except Exception:  # noqa: BLE001
        reason = None

    print(json.dumps({"decision": "block", "reason": reason}) if reason else "{}")


if __name__ == "__main__":
    main()
