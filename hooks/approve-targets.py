#!/usr/bin/env python3
"""Prints the PR number of each bot-review APPROVE run in the shell command read from stdin."""

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from scannerlib.scanner import parse
from scannerlib.words import is_command_query, resolve

BOT_REVIEW_RUN = ["gh", "workflow", "run", "bot-review.yml"]
REPOSITORY = "shuck-dev/volley"
REPOSITORY_FLAG = re.compile(r"^(-R=?|--repo(=|$))(?P<value>.*)$")

# One `gh workflow run` input, with its flag as a word of its own or attached.
INPUT = re.compile(r"^(-f|-F|--field=|--raw-field=)?(?P<name>pr|event)=(?P<value>.*)$", re.DOTALL)


def names_another_repository(words):
    for index, word in enumerate(words):
        flag = REPOSITORY_FLAG.match(word)

        if flag and (flag["value"] or "".join(words[index + 1 : index + 2])) != REPOSITORY:
            return True

    return False


def certain_to_run(commands):
    """The commands not after `||` and not inside a then or else branch, which may never run."""
    in_branch = []
    previous_operator = ""

    for command in commands:
        words = command.words

        if words[:1] in (["then"], ["else"]) and in_branch:
            in_branch[-1] = True

        if next((word for word in words if word not in ("then", "else", "do", "{", "!")), "") == "if":
            in_branch.append(False)
        elif words[:1] == ["fi"] and in_branch:
            in_branch.pop()

        if previous_operator != "||" and not any(in_branch):
            yield command

        previous_operator = command.operator


def approved_pr(words):
    """The PR number this one simple command approves, else an empty string."""

    if is_command_query(words):
        return ""

    words, _ = resolve(words)

    if words[: len(BOT_REVIEW_RUN)] != BOT_REVIEW_RUN or names_another_repository(words):
        return ""

    inputs = {}

    for word in words[len(BOT_REVIEW_RUN) :]:
        match = INPUT.match(word)

        if match:
            inputs[match["name"]] = match["value"]

    number = inputs.get("pr", "")

    if inputs.get("event") != "APPROVE" or not re.fullmatch(r"[0-9]+", number):
        return ""

    return number


def main():
    commands = certain_to_run(parse(sys.stdin.read()))
    numbers = [approved_pr(command.words) for command in commands]

    for number in dict.fromkeys(filter(None, numbers)):
        print(number)


if __name__ == "__main__":
    main()
