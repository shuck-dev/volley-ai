"""Reads the body each `gh pr create` or `gh pr edit` in a command line sets."""

import os
import re

from guardlib.block_rules import gh_args
from guardlib.shell_runs import SCANNER, name_of, runs_of

BODY_SUBCOMMANDS = (["pr", "create"], ["pr", "new"], ["pr", "edit"])
BODY_FLAGS = {"--body": "text", "-b": "text", "--body-file": "file", "-F": "file"}
# The other options of the two subcommands that take a value, so a value is never read as a flag.
OTHER_VALUE_LETTERS = set("tBHralmpTR")
OTHER_VALUE_OPTIONS = {"--title", "--base", "--head", "--repo"}
SUBSTITUTION = "$()"
WHOLE_EXPANSION = re.compile(r"\$\(\)|`|\$\w+|\$\{[^}]*\}")


def short_body_flag(word):
    """The body flag in a short cluster such as `-db`, with the value attached to it or None."""

    for index, letter in enumerate(word[1:], start=1):
        flag = f"-{letter}"
        attached = word[index + 1 :]

        if flag in BODY_FLAGS:
            return flag, attached.removeprefix("=") if attached else None

        if letter in OTHER_VALUE_LETTERS:
            return None, attached or None

    return None, ""


def body_option(args):
    """The kind and value of the last body option, or None when the command sets no body."""
    found = None
    words = iter(args)

    for word in words:
        if word.startswith("--"):
            flag, equals, value = word.partition("=")
            value = value if equals else None
            takes_value = flag in BODY_FLAGS or flag in OTHER_VALUE_OPTIONS
        elif word.startswith("-") and len(word) > 1:
            flag, value = short_body_flag(word)
            takes_value = value is None
        else:
            continue

        if takes_value and value is None:
            value = next(words, None)

        if flag in BODY_FLAGS and value is not None:
            found = BODY_FLAGS[flag], value

    return found


def heredoc_of_cat(run):
    """The heredoc text a bare `cat` prints, or None for any other command."""

    if run is None or run.words != ["cat"] or len(run.bodies) != 1:
        return None

    return run.bodies[0]


def read_body_file(path, directory, changes_directory):
    path = os.path.expanduser(path)

    if not os.path.isabs(path):
        if changes_directory or not directory:
            return None

        path = os.path.join(directory, path)

    if not os.path.isfile(path):
        return None

    try:
        with open(path, encoding="utf-8") as file:
            return file.read()
    except (OSError, UnicodeDecodeError):
        return None


def body_text(option, run, previous, directory, changes_directory):
    """The text the option puts in the PR, or None when it cannot be read before the call."""
    kind, value = option

    if kind == "file":
        if value == "-":
            return run.bodies[0] if len(run.bodies) == 1 else None

        return read_body_file(value, directory, changes_directory)

    if value == SUBSTITUTION and sum(word.count(SUBSTITUTION) for word in run.words) == 1:
        return heredoc_of_cat(previous)

    return None if WHOLE_EXPANSION.fullmatch(value) else value


def pr_bodies(command, directory):
    """One entry per PR body the command sets, None for a body that cannot be read."""
    runs, _ = runs_of(SCANNER, command)
    changes_directory = any(name_of(run.words) in ("cd", "pushd") for run in runs)
    bodies = []
    previous = None

    for run in runs:
        args = gh_args(run.words[1:]) if name_of(run.words) == "gh" else []
        option = body_option(args[2:]) if args[:2] in BODY_SUBCOMMANDS else None

        if option:
            bodies.append(body_text(option, run, previous, directory, changes_directory))

        previous = run

    return bodies
