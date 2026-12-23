#!/usr/bin/env python3
"""Prints the PR number of each bot-review APPROVE run in the shell command read from stdin."""

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from scannerlib.scanner import parse
from scannerlib.words import is_command_query, resolve

BOT_REVIEW_RUN = ["gh", "workflow", "run", "bot-review.yml"]

# One `gh workflow run` input, with its flag as a word of its own or attached.
INPUT = re.compile(r"^(-f|-F|--field=|--raw-field=)?(?P<name>pr|event)=(?P<value>.*)$", re.DOTALL)


def approved_pr(words):
    """The PR number this one simple command approves, else an empty string."""

    if is_command_query(words):
        return ""

    words, _ = resolve(words)

    if words[: len(BOT_REVIEW_RUN)] != BOT_REVIEW_RUN:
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
    numbers = [approved_pr(command.words) for command in parse(sys.stdin.read())]

    for number in dict.fromkeys(filter(None, numbers)):
        print(number)


if __name__ == "__main__":
    main()
