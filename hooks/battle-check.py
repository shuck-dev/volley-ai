#!/usr/bin/env python3
"""Blocks the stop once per PR when a PR opened this session has no reviewer dispatched. It cannot see a PR that a minion opened."""

import json
import os
import re
import subprocess
import sys

GH_LOOKUP_TIMEOUT_SECONDS = 5

REVIEWERS = [
    "code-quality", "architecture", "gdscript-conventions", "signals-lifecycle",
    "save-format-warden", "test-coverage", "godot-scene", "asset-pipeline",
    "ci-and-workflows", "docs-and-writing", "copy-reviewer", "devils-advocate", "repetition-reviewer",
]

PULL_URL = re.compile(r"github\.com/shuck-dev/volley/pull/(?P<number>[0-9]+)")
CREATE_COMMAND = re.compile(r"gh\s+pr\s+create")
HEAD_FLAG = re.compile(r"""(--head|-H)[\s=]+["']?([^\s"']+)""")
REPO_FLAG = re.compile(r"""(--repo|-R)[\s=]+["']?([^\s"']+)""")
AGENT_ID = re.compile(r"agentId: (?P<agent>[A-Za-z0-9]+)")

BLOCK_REASON = (
    "battle-check: opened with no reviewer dispatched:{pending}. Load the battle skill and battle it now: "
    "a main PR gets its path-matched reviewers; an off-stream PR (a sweep, chore, docs, config or small fix) "
    "gets one reviewer, the best path-matched one, code-quality when nothing narrower fits. Then stop."
)


def allow():
    print("{}")

    return 0


def load_rows(transcript_path):
    """The transcript's parsed rows, with subagent rows and unreadable lines dropped."""
    rows = []

    with open(transcript_path, encoding="utf-8", errors="replace") as transcript:
        for line in transcript:
            try:
                row = json.loads(line)
            except ValueError:
                continue

            if isinstance(row, dict) and row.get("isSidechain") is not True:
                rows.append(row)

    return rows


def content_blocks(row):
    content = (row.get("message") or {}).get("content")

    return [block for block in content if isinstance(block, dict)] if isinstance(content, list) else []


def flatten_result(content):
    if isinstance(content, list):
        return "\n".join(
            block.get("text") or "" if isinstance(block, dict) else "" for block in content
        )

    return content if isinstance(content, str) else json.dumps(content)


def tool_results(rows):
    """Every tool result as {id, out, is_error}."""
    results = []

    for row in rows:
        if row.get("type") != "user":
            continue

        for block in content_blocks(row):
            if block.get("type") == "tool_result":
                results.append({
                    "id": block.get("tool_use_id"),
                    "out": flatten_result(block.get("content")),
                    "is_error": block.get("is_error"),
                })

    return results


def tool_uses(rows):
    """Every assistant tool call as {at, id, name, input, cwd, branch}, at being the row's index."""
    uses = []

    for at, row in enumerate(rows):
        if row.get("type") != "assistant":
            continue

        for block in content_blocks(row):
            if block.get("type") == "tool_use":
                uses.append({
                    "at": at,
                    "id": block.get("id"),
                    "name": block.get("name"),
                    "input": block.get("input") if isinstance(block.get("input"), dict) else {},
                    "cwd": row.get("cwd"),
                    "branch": row.get("gitBranch"),
                })

    return uses


def find_creates(uses, results):
    """Every successful `gh pr create`, with the PR number its output named (None when piped)."""
    creates = []

    for use in uses:
        command = use["input"].get("command") or ""

        if use["name"] != "Bash" or not CREATE_COMMAND.search(command):
            continue

        result = next((candidate for candidate in results if candidate["id"] == use["id"] and candidate["is_error"] is not True), None)

        if result is None:
            continue

        pull = PULL_URL.search(result["out"])
        creates.append({
            "at": use["at"],
            "cwd": use["cwd"],
            "branch": use["branch"],
            "command": command,
            "number": pull.group("number") if pull else None,
        })

    return creates


def flag_value(pattern, command):
    match = pattern.search(command)

    return match.group(2) if match else ""


def stdout_in_directory(directory, arguments, timeout=None):
    """The command's stripped stdout, or empty when it cannot start or times out."""
    try:
        completed = subprocess.run(
            arguments, cwd=directory, capture_output=True, text=True, timeout=timeout, check=False
        )
    except (OSError, subprocess.SubprocessError):
        return ""

    return completed.stdout.strip()


def open_pr_number_on_head(directory, repo, head):
    arguments = ["gh", "pr", "list"]

    if repo:
        arguments += ["-R", repo]

    arguments += ["--head", head, "--state", "open", "--json", "number", "-q", ".[0].number"]

    return stdout_in_directory(directory, arguments, GH_LOOKUP_TIMEOUT_SECONDS)


def is_directory(path):
    return bool(path) and os.path.isdir(path)


def resolve_number(create, head):
    """The PR number the create's output named, else the open PR on its --head branch, else empty."""

    if create["number"]:
        return create["number"]

    if not head or not is_directory(create["cwd"]):
        return ""

    return open_pr_number_on_head(create["cwd"], flag_value(REPO_FLAG, create["command"]), head)


def resolve_branch(create, head):
    """The branch a reviewer brief can name before the PR number exists."""

    if head:
        return head

    if is_directory(create["cwd"]):
        session_branch = stdout_in_directory(create["cwd"], ["git", "branch", "--show-current"])

        if session_branch:
            return session_branch

    return create["branch"] or ""


def resolve_creates(creates):
    """Each create with a known PR number, as {at, number, branch}, a piped create's number coming from its --head PR."""
    resolved = []

    for create in creates:
        head = flag_value(HEAD_FLAG, create["command"]).split(":", 1)[-1]
        number = resolve_number(create, head)

        if not number.isascii() or not number.isdigit():
            continue

        resolved.append({"at": create["at"], "number": number, "branch": resolve_branch(create, head)})

    return resolved


def is_reviewer_launch(use, reviewers=REVIEWERS):
    return use["name"] == "Agent" and use["input"].get("subagent_type") in reviewers


def reviewer_targets(uses, results, reviewers=REVIEWERS):
    """Every handle a running reviewer answers to: its agent id, its name and its type."""
    targets = []

    for use in uses:
        if not is_reviewer_launch(use, reviewers):
            continue

        launch_results = [result for result in results if result["id"] == use["id"]]

        for result in launch_results:
            match = AGENT_ID.search(result["out"])

            if match:
                targets.append(match.group("agent"))

        name = use["input"].get("name")

        if name is not None and name is not False:
            targets.append(name)

        targets.append(use["input"]["subagent_type"])

    return targets


def brief_of(use):
    """The text a dispatch can name a PR in. A SendMessage counts by its message only, not its summary."""

    if use["name"] == "SendMessage":
        message = use["input"].get("message")

        return message if isinstance(message, str) else ""

    return (use["input"].get("description") or "") + " " + (use["input"].get("prompt") or "")


def find_reviewer_dispatches(uses, results, reviewers=REVIEWERS):
    """Every reviewer dispatch as {at, brief}: a new reviewer, or a message to a known one."""
    targets = reviewer_targets(uses, results, reviewers)
    reviewer_dispatches = []

    for use in uses:
        is_message_to_reviewer = (
            use["name"] == "SendMessage"
            and isinstance(use["input"].get("to"), str)
            and use["input"]["to"] in targets
        )

        if is_reviewer_launch(use, reviewers) or is_message_to_reviewer:
            reviewer_dispatches.append({"at": use["at"], "brief": brief_of(use)})

    return reviewer_dispatches


def names_number(brief, number):
    return re.search(r"(^|[^0-9])" + number + r"([^0-9]|$)", brief) is not None


def names_branch(brief, branch):
    # A brief may write the branch bare, as origin/<branch>, as a full ref or in a git range.
    start = r"(^|[^A-Za-z0-9._/-]|\.\.)(refs/heads/|(refs/remotes/)?origin/)?"
    # A dot ends the name only at the end of a sentence, so the base of a range does not count.
    end = r"($|[^A-Za-z0-9_/.-]|\.($|[^A-Za-z0-9_/.-]))"

    # No PR's head is main, but a create without --head can take it from the session directory.
    if not branch or branch == "main":
        return False

    return re.search(start + re.escape(branch) + end, brief) is not None


def is_reviewed(create, reviewer_dispatches):
    return any(
        (dispatch["at"] >= create["at"] and names_number(dispatch["brief"], create["number"]))
        or names_branch(dispatch["brief"], create["branch"])
        for dispatch in reviewer_dispatches
    )


def unreviewed_numbers(creates, reviewer_dispatches):
    return sorted({create["number"] for create in creates if not is_reviewed(create, reviewer_dispatches)})


def claim_stamps(stamps_directory, session_id, numbers):
    """The numbers not yet asked about this session, each marked asked. None when the stamps cannot be written."""
    try:
        os.makedirs(stamps_directory, exist_ok=True)
    except OSError:
        return None

    pending = []

    for number in numbers:
        stamp = os.path.join(stamps_directory, f"{session_id}-{number}")

        if os.path.exists(stamp):
            continue

        try:
            open(stamp, "a", encoding="utf-8").close()
        except OSError:
            return None

        pending.append(number)

    return pending


def decide():
    try:
        hook_input = json.load(sys.stdin)
    except ValueError:
        return allow()

    transcript_path = hook_input.get("transcript_path") or ""
    session_id = hook_input.get("session_id") or "unknown"
    stamps_directory = os.environ.get("VOLLEY_BATTLE_STAMPS") or os.path.join(
        os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "volley-battle-check"
    )

    if not transcript_path or not os.path.isfile(transcript_path):
        return allow()

    try:
        rows = load_rows(transcript_path)
    except OSError:
        return allow()

    uses = tool_uses(rows)
    results = tool_results(rows)
    creates = resolve_creates(find_creates(uses, results))
    unreviewed = unreviewed_numbers(creates, find_reviewer_dispatches(uses, results))

    if not unreviewed:
        return allow()

    pending = claim_stamps(stamps_directory, session_id, unreviewed)

    if not pending:
        return allow()

    print(json.dumps({
        "decision": "block",
        "reason": BLOCK_REASON.format(pending="".join(f" #{number}" for number in pending)),
    }))

    return 0


def main():
    try:
        return decide()
    # Fails open so a malformed row or a parser bug never blocks a stop.
    except Exception:  # noqa: BLE001
        return allow()


if __name__ == "__main__":
    sys.exit(main())
