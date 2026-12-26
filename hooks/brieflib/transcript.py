"""Reads a Claude Code transcript. plugins/lib/claude-transcript.js writes OpenCode sessions in the same shape."""

import json
import re
from datetime import datetime

AGENT_ID = re.compile(r"agentId: (?P<agent>[A-Za-z0-9_]+)")
FENCED_CODE = re.compile(r"```.*?```", re.DOTALL)
QUOTED_OR_CODE = re.compile(r"`[^`\n]*`|\"[^\"\n]*\"|“[^”\n]*”")
QUESTION = re.compile(r"\?(?=[)\]*_]*(\s|$))")


def load_rows(path):
    """The main conversation's rows, with subagent rows and unreadable lines dropped."""
    rows = []

    with open(path, encoding="utf-8", errors="replace") as transcript:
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

    if not isinstance(content, list):
        return []

    return [block for block in content if isinstance(block, dict)]


def text_of(content):
    """The text of a string or a block list, or empty for anything else."""

    if isinstance(content, str):
        return content

    if not isinstance(content, list):
        return ""

    return "\n".join(
        block.get("text") or ""
        for block in content
        if isinstance(block, dict) and block.get("type") == "text"
    )


def time_of(row):
    # A queued message keeps the time Josh sent it on the attachment itself.
    sent = (row.get("attachment") or {}).get("timestamp") or row.get("timestamp")

    try:
        return datetime.fromisoformat(sent)
    except (TypeError, ValueError):
        return None


def is_human(origin):
    return isinstance(origin, dict) and origin.get("kind") == "human"


def human_text(row):
    """What Josh typed in this row, or None for a notification, tool result or harness message."""

    # A message sent while a turn is running is saved as a queued attachment.
    if row.get("type") == "attachment":
        attachment = row.get("attachment") or {}

        if attachment.get("type") != "queued_command" or not is_human(attachment.get("origin")):
            return None

        return text_of(attachment.get("prompt"))

    if row.get("type") != "user" or row.get("isMeta") or not is_human(row.get("origin")):
        return None

    if any(block.get("type") == "tool_result" for block in content_blocks(row)):
        return None

    return text_of((row.get("message") or {}).get("content"))


def picked_answers(row, question_ids):
    """What Josh answered an AskUserQuestion call with, one text per question."""
    data = row.get("toolUseResult")
    answers = data.get("answers") if isinstance(data, dict) else None

    if not isinstance(answers, dict):
        return []

    answered = any(
        block.get("tool_use_id") in question_ids and block.get("is_error") is not True
        for block in content_blocks(row)
        if block.get("type") == "tool_result"
    )

    if not answered:
        return []

    return [", ".join(answer) if isinstance(answer, list) else str(answer) for answer in answers.values()]


def josh_messages(rows):
    """Every message Josh sent or answer he gave, as (time, text)."""
    messages = []
    question_ids = {use.get("id") for use in tool_uses(rows) if use.get("name") == "AskUserQuestion"}

    for row in rows:
        text = human_text(row)
        sent = time_of(row)

        if not sent:
            continue

        if text:
            messages.append((sent, text))

        messages.extend((sent, answer) for answer in picked_answers(row, question_ids))

    return messages


def asks_a_question(block):
    if block.get("type") == "tool_use":
        return block.get("name") == "AskUserQuestion"

    if block.get("type") != "text":
        return False

    prose = QUOTED_OR_CODE.sub("", FENCED_CODE.sub("", block.get("text") or ""))

    return QUESTION.search(prose) is not None


def last_question_time(rows):
    """When the dispatcher last asked Josh something, or None."""
    asked = None

    for row in rows:
        if row.get("type") == "assistant" and any(map(asks_a_question, content_blocks(row))):
            asked = time_of(row) or asked

    return asked


def tool_uses(rows):
    return [
        block
        for row in rows
        if row.get("type") == "assistant"
        for block in content_blocks(row)
        if block.get("type") == "tool_use"
    ]


def tool_results(rows):
    """Each tool call's result by its id, as {text, is_error, data}."""
    results = {}

    for row in rows:
        if row.get("type") != "user":
            continue

        for block in content_blocks(row):
            if block.get("type") != "tool_result":
                continue

            data = row.get("toolUseResult")
            results[block.get("tool_use_id")] = {
                "text": text_of(block.get("content")),
                "is_error": block.get("is_error") is True,
                "data": data if isinstance(data, dict) else {},
            }

    return results


def launched_agent_id(result):
    agent_id = result["data"].get("agentId")

    if agent_id:
        return agent_id

    match = AGENT_ID.search(result["text"])

    return match.group("agent") if match else None
