"""Reads the body each `gh pr create`, `gh pr edit` or review workflow run in a command line sends."""

import os
import re
from types import SimpleNamespace

from guardlib.block_rules import gh_args
from guardlib.shell_runs import SCANNER, name_of, runs_of, shell_call
from guardlib.walk import resolve_dir

BODY_SUBCOMMANDS = ("create", "new", "edit")
BODY_FLAGS = {"--body": "text", "-b": "text", "--body-file": "file", "-F": "file"}
# Every other option of the two subcommands that takes a value, so a value is never read as a flag.
OTHER_VALUE_LETTERS = set("tBHralmpTR")
OTHER_VALUE_OPTIONS = frozenset(
    "--title --base --head --reviewer --assignee --label --milestone --project --template --recover --repo --attach "
    "--add-assignee --add-label --add-project --add-reviewer "
    "--remove-assignee --remove-label --remove-project --remove-reviewer".split()
)
REVIEW_WORKFLOW = "bot-review.yml"
# `gh workflow run` takes an input as `-f key=value`, and `-F` also reads `key=@file`.
FIELD_FLAG = re.compile(r"(-f|-F|--field|--raw-field)(?:=?(.+))?")
TYPED_FIELD_FLAGS = ("-F", "--field")
# These only read a file they name, so only a redirect makes them write it.
READING_COMMANDS = frozenset("wc cat head tail grep ls".split())
# Ends where a redirect's target file name starts, past any directories and an opening quote.
OUTPUT_REDIRECT = r""">[>&|]?[ \t]*(?:"[^"\n]*|'[^'\n]*|[^\s;&|<>"']*)"""
# A substitution is read as its number between NULs, which no command line can spell.
SUBSTITUTION = re.compile(r"\x00(\d+)\x00")
ONLY_EXPANSIONS = re.compile(r"(?:\s*(?:\$\w+|\$\{[^}]*\}|\$[@*#?$!]|\$\(\(\)\)))+\s*")


def numbering_scanner(substitutions, commands_by_words):
    """The shared scanner, also noting what each substitution runs and where each command ends."""

    class NumberingScanner(SCANNER.Scanner):
        def numbered(self, scan):
            first = len(self.commands)
            placeholder = scan()

            if placeholder == "$(())":
                return placeholder

            substitutions.append(self.commands[first:])

            return f"\x00{len(substitutions) - 1}\x00"

        def scan_substitution(self):
            return self.numbered(super().scan_substitution)

        def scan_backticks(self):
            return self.numbered(super().scan_backticks)

        def finish(self, builder, operator):
            before = len(self.commands)
            super().finish(builder, operator)

            if len(self.commands) > before:
                command = self.commands[-1]
                command.source, command.end = self.text, self.position
                commands_by_words[id(command.words)] = command

    return SimpleNamespace(**{**vars(SCANNER), "Scanner": NumberingScanner})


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


def pr_args(words):
    """The words after `gh pr create` or `gh pr edit`, or None for any other command."""

    if name_of(words) != "gh":
        return None

    group = gh_args(words[1:])

    if group[:1] != ["pr"]:
        return None

    rest = gh_args(group[1:])

    return rest[1:] if rest and rest[0] in BODY_SUBCOMMANDS else None


def review_args(words):
    """The words after `gh workflow run` for the review workflow, or None for any other command."""

    if name_of(words) != "gh":
        return None

    group = gh_args(words[1:])

    if group[:1] != ["workflow"]:
        return None

    rest = gh_args(group[1:])

    if rest[:1] != ["run"] or not any(os.path.basename(word) == REVIEW_WORKFLOW for word in rest):
        return None

    return rest[1:]


def body_field(args):
    """The flag and value of the last `body` input, or None when the run sends none."""
    found = None
    words = iter(args)

    for word in words:
        match = FIELD_FLAG.fullmatch(word)

        if not match:
            continue

        flag, attached = match.groups()
        key, equals, value = (attached or next(words, "")).partition("=")

        if key == "body" and equals:
            found = flag, value

    return found


def may_write_named(run, name):
    """True when the run names the file and is not known to only read it."""

    if name_of(run.words) in READING_COMMANDS or name_of(run.words) == "eval":
        return False

    call = shell_call(run.words)
    # A `-c` script is left out, as each command inside it is judged as its own run.
    words = [word for word in run.raw if call is None or word != call.string]

    return re.search(name, "\n".join([*words, *run.bodies])) is not None


class Command:
    """One command line, read once for the bodies its gh calls send."""

    def __init__(self, text, directory):
        self.text = text
        self.directory = directory
        self.substitutions = []
        self.commands_by_words = {}
        scanner = numbering_scanner(self.substitutions, self.commands_by_words)
        self.runs, _ = runs_of(scanner, text)
        self.changes_directory = any(name_of(run.words) in ("cd", "pushd") for run in self.runs)

    def written_earlier(self, path, run):
        """True when a part of the command ahead of the run may write the file."""
        command = self.commands_by_words.get(id(run.raw))
        nested = command is None or command.source != self.text
        ahead = self.text if nested else command.source[: command.end]
        name = rf"(?<![\w.-]){re.escape(os.path.basename(path))}(?![\w.-])"

        if re.search(OUTPUT_REDIRECT + name, ahead):
            return True

        index = next(index for index, other in enumerate(self.runs) if other is run)

        return any(may_write_named(earlier, name) for earlier in self.runs[:index])

    def file_text(self, path, run):
        if self.changes_directory and not path.startswith(("/", "~")):
            return None

        resolved = resolve_dir(self.directory, path)

        if not os.path.isfile(resolved) or self.written_earlier(path, run):
            return None

        try:
            with open(resolved, encoding="utf-8") as file:
                return file.read()
        except (OSError, UnicodeDecodeError):
            return None

    def heredoc_of_cat(self, number):
        """The heredoc text a substitution prints when it is a bare `cat`, or None."""
        commands = self.substitutions[number]

        if len(commands) != 1 or commands[0].words != ["cat"]:
            return None

        bodies = getattr(commands[0], "heredoc_bodies", [])

        return bodies[0] if len(bodies) == 1 else None

    def literal_text(self, value):
        """The text a word stands for, or None when the shell has yet to expand it."""
        substitution = SUBSTITUTION.fullmatch(value)

        if substitution:
            return self.heredoc_of_cat(int(substitution.group(1)))

        if SUBSTITUTION.search(value) or ONLY_EXPANSIONS.fullmatch(value):
            return None

        return value

    def pr_bodies(self):
        """One entry per PR body the command sets, None for a body that cannot be read."""
        bodies = []

        for run in self.runs:
            args = pr_args(run.words)
            option = body_option(args) if args is not None else None

            if not option:
                continue

            kind, value = option

            if kind == "text":
                bodies.append(self.literal_text(value))
            elif value == "-":
                bodies.append(run.bodies[0] if len(run.bodies) == 1 else None)
            else:
                bodies.append(self.file_text(value, run))

        return bodies

    def review_bodies(self):
        """One entry per review body the command sends, None for a body that cannot be read."""
        bodies = []

        for run in self.runs:
            args = review_args(run.words)

            if args is None:
                continue

            field = body_field(args)

            if "--json" in args:
                bodies.append(None)
            elif field:
                flag, value = field

                if flag in TYPED_FIELD_FLAGS and value.startswith("@"):
                    bodies.append(self.file_text(value[1:], run))
                else:
                    bodies.append(self.literal_text(value))

        return bodies


def pr_bodies(command, directory):
    return Command(command, directory).pr_bodies()


def review_bodies(command, directory):
    return Command(command, directory).review_bodies()
