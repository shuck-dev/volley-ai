#!/usr/bin/env python3
"""Denies a Bash command that pipes a project runner's output into another command.

A pipe hides the runner's exit code behind the last command's and lets `tail` or `head` cut the list of failed checks.
The scanner splits the command into simple commands the way a shell would, through quotes, `$(...)`, backticks, groups and heredocs.
Each simple command records the operator that follows it, so only a runner followed by a pipe is denied.
"""

import json
import re
import sys
from dataclasses import dataclass, field

RUNNER_PATH = re.compile(r"(^|/)(watch-ci\.sh|watch-merge\.sh)$|(^|/)\.ci/.*\.(sh|py)$")
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
RESERVED_WORDS = {
    "if",
    "then",
    "elif",
    "else",
    "while",
    "until",
    "do",
    "!",
    "{",
    "time",
}
WRAPPERS = {
    "nohup": set(),
    "command": set(),
    "exec": set(),
    "stdbuf": set(),
    "env": {"-u"},
    "nice": {"-n"},
    "sudo": {"-u", "-g"},
}
SHELLS = {"bash", "sh", "zsh", "dash"}
PIPES = {"|", "|&"}
WHITESPACE = " \t"

MESSAGE = (
    "{runner} has its output piped into another command. The pipe replaces the runner's exit code with the last "
    "command's and lets a head or tail cut the list of failed checks, so a failure reads as a pass. "
    "Run it unpiped, or redirect it to a file and read the whole file: "
    "`{runner} ... > /tmp/runner.log 2>&1; echo exit=$?`."
)


@dataclass
class Command:
    words: list
    stdout_redirected: bool
    operator: str
    group_piped: bool = False


@dataclass
class Builder:
    """The simple command being read, one character at a time."""

    heredoc_delimiters: list
    words: list = field(default_factory=list)
    buffer: str = ""
    has_word: bool = False
    stdout_redirected: bool = False
    redirect: tuple = None

    def add_text(self, text):
        self.buffer += text
        self.has_word = True

    def end_word(self):
        if not self.has_word:
            return

        word, self.buffer, self.has_word = self.buffer, "", False

        if self.redirect is None:
            self.words.append(word)

            return

        kind, duplicates = self.redirect
        self.redirect = None

        if kind == "heredoc":
            self.heredoc_delimiters.append(word)
        elif kind == "stdout" and not (duplicates and word == "1"):
            self.stdout_redirected = True

    def start_redirect(self, kind, duplicates=False):
        self.end_word()
        self.redirect = (kind, duplicates)

    def is_empty(self):
        return not self.words and not self.has_word


class Scanner:
    builder_class = Builder

    def __init__(self, text):
        self.text = text
        self.position = 0
        self.commands = []
        self.heredoc_delimiters = []
        self.closed_group_start = None
        self.brace_starts = []

    def scan(self, closer=None):
        """Reads commands until the closing parenthesis of a substitution, or the end of the text."""
        builder = self.builder_class(self.heredoc_delimiters)
        group_starts = []

        while self.position < len(self.text):
            char = self.text[self.position]
            following = self.text[self.position + 1 : self.position + 2]

            if char == "\\":
                self.position += 2

                if following != "\n":
                    builder.add_text(following)
            elif char == "'":
                end = self.text.find("'", self.position + 1)
                end = len(self.text) if end < 0 else end
                builder.add_text(self.text[self.position + 1 : end])
                self.position = end + 1
            elif char == '"':
                self.position += 1
                builder.add_text(self.scan_double_quoted())
            elif char == "$" and following == "(":
                builder.add_text(self.scan_substitution())
            elif char == "$" and following == "{":
                builder.add_text(self.skip_braces())
            elif char == "`":
                builder.add_text(self.scan_backticks())
            elif char in WHITESPACE:
                builder.end_word()
                self.position += 1
            elif char == "#" and not builder.has_word:
                end = self.text.find("\n", self.position)
                self.position = len(self.text) if end < 0 else end
            elif char == "\n":
                self.finish(builder, ";")
                self.position += 1
                self.skip_heredoc_bodies()
            elif char == ";":
                self.finish(builder, ";")
                self.position += 1
            elif char == "&" and following == "&":
                self.finish(builder, "&&")
                self.position += 2
            elif char == "&" and following == ">":
                self.position += 2
                self.position += self.text.startswith(">", self.position)
                builder.start_redirect("stdout")
            elif char == "&":
                self.finish(builder, "&")
                self.position += 1
            elif char == "|":
                operator = {"|": "||", "&": "|&"}.get(following, "|")
                self.finish(builder, operator)
                self.position += len(operator)
            elif char == "(" and builder.buffer and builder.buffer[-1] in "@+?!*":
                builder.add_text(self.scan_extglob())
            elif char == "(":
                self.finish(builder, ";")
                group_starts.append(len(self.commands))
                self.position += 1
            elif char == ")":
                self.finish(builder, ";")
                self.position += 1

                if group_starts:
                    self.closed_group_start = group_starts.pop()
                elif closer == ")":
                    return
            elif char in "<>" and following == "(":
                builder.add_text(self.scan_substitution())
            elif char in "<>":
                self.scan_redirect(builder)
            else:
                builder.add_text(char)
                self.position += 1

        self.finish(builder, None)

    def scan_double_quoted(self):
        text = ""

        while self.position < len(self.text):
            char = self.text[self.position]
            following = self.text[self.position + 1 : self.position + 2]

            if char == '"':
                self.position += 1
                break

            if char == "\\":
                text += following
                self.position += 2
            elif char == "$" and following == "(":
                text += self.scan_substitution()
            elif char == "`":
                text += self.scan_backticks()
            else:
                text += char
                self.position += 1

        return text

    def scan_extglob(self):
        """Scans an extglob pattern such as `@(main)` into one word, still reading what runs inside it."""
        depth = 0
        text = ""

        while self.position < len(self.text):
            char = self.text[self.position]
            following = self.text[self.position + 1 : self.position + 2]

            if char == "\\":
                if following != "\n":
                    text += following

                self.position += 2
            elif char == "'":
                end = self.text.find("'", self.position + 1)
                end = len(self.text) if end < 0 else end
                text += self.text[self.position + 1 : end]
                self.position = end + 1
            elif char == '"':
                self.position += 1
                text += self.scan_double_quoted()
            elif char == "$" and following == "(":
                text += self.scan_substitution()
            elif char == "$" and following == "{":
                text += self.skip_braces()
            elif char in "<>" and following == "(":
                text += self.scan_substitution()
            elif char == "`":
                text += self.scan_backticks()
            else:
                text += char
                self.position += 1

                if char == "(":
                    depth += 1
                elif char == ")":
                    depth -= 1

                if depth == 0:
                    break

        return text

    def scan_substitution(self):
        """Scans `$(...)` or `<(...)` into the same command list, so a runner inside is checked too."""
        self.position += 2

        if self.text.startswith("(", self.position):
            return self.skip_arithmetic()

        self.scan(closer=")")

        return "$()"

    def skip_arithmetic(self):
        depth = 1

        while self.position < len(self.text) and depth > 0:
            depth += {"(": 1, ")": -1}.get(self.text[self.position], 0)
            self.position += 1

        return "$(())"

    def skip_braces(self):
        self.position += 1
        depth = 0

        while self.position < len(self.text):
            depth += {"{": 1, "}": -1}.get(self.text[self.position], 0)
            self.position += 1

            if depth == 0:
                break

        return "${}"

    def scan_backticks(self):
        end = self.position + 1

        while end < len(self.text) and self.text[end] != "`":
            end += 2 if self.text[end] == "\\" else 1

        inner = Scanner(self.text[self.position + 1 : end])
        inner.scan()
        self.commands.extend(inner.commands)
        self.position = end + 1

        return "`"

    def scan_redirect(self, builder):
        descriptor = (
            builder.buffer if builder.has_word and builder.buffer.isdigit() else None
        )

        if descriptor is None:
            builder.end_word()
        else:
            builder.buffer, builder.has_word = "", False

        char = self.text[self.position]
        self.position += 1

        if char == "<":
            if self.text.startswith("<<<", self.position - 1):
                self.position += 2
                builder.start_redirect("other")
            elif self.text.startswith("<", self.position):
                self.position += 1
                self.position += self.text.startswith("-", self.position)
                builder.start_redirect("heredoc")
            else:
                self.position += self.text.startswith("&", self.position)
                builder.start_redirect("other")

            return

        self.position += self.text.startswith(">", self.position)
        self.position += self.text.startswith("|", self.position)
        duplicates = self.text.startswith("&", self.position)
        self.position += duplicates
        builder.start_redirect(
            "stdout" if descriptor in (None, "1") else "other", duplicates
        )

    def skip_heredoc_bodies(self):
        for delimiter in self.heredoc_delimiters:
            while self.position < len(self.text):
                end = self.text.find("\n", self.position)
                end = len(self.text) if end < 0 else end
                line = self.text[self.position : end]
                self.position = min(end + 1, len(self.text))

                if line.lstrip("\t") == delimiter:
                    break

        self.heredoc_delimiters.clear()

    def finish(self, builder, operator):
        """Ends the simple command, recording the operator that follows it."""
        builder.end_word()

        if builder.words == ["}"]:
            self.mark_group(
                self.brace_starts.pop() if self.brace_starts else None,
                builder,
                operator,
            )
            builder.words = []
            builder.stdout_redirected = False

            return

        if not builder.words:
            start, self.closed_group_start = self.closed_group_start, None
            self.mark_group(start, builder, operator)
            builder.stdout_redirected = False

            return

        if builder.words[0] == "{":
            self.brace_starts.append(len(self.commands))

        self.commands.append(
            Command(builder.words, builder.stdout_redirected, operator or "")
        )
        builder.words = []
        builder.stdout_redirected = False

    def mark_group(self, start, builder, operator):
        """A `( ... ) | tail` or `{ ...; } | tail` pipes everything the group ran."""

        if start is None or operator not in PIPES:
            return

        for command in self.commands[start:]:
            command.group_piped = operator == "|&" or not builder.stdout_redirected


def parse(text):
    scanner = Scanner(text)
    scanner.scan()

    return scanner.commands


def base_name(word):
    return word.rsplit("/", 1)[-1]


def name_of(words):
    """The command name of a word list, without its directory, or an empty string."""

    return base_name(words[0]) if words else ""


def is_command_query(words):
    """True for `command -v x` and `command -V x`, which look a command up and run nothing.

    Only the flags before the first non-flag word count, and `--` ends them, so `command rm -rfv x` runs rm.
    A short cluster such as `-pv` is a lookup when it holds v or V.
    """

    for index, word in enumerate(words):
        if base_name(word) == "command":
            flags = []

            for flag in words[index + 1 :]:
                if flag == "--" or not flag.startswith("-"):
                    break

                flags.append(flag)

            return any(
                not flag.startswith("--") and "v" in flag.lower() for flag in flags
            )

        if not (
            ASSIGNMENT.match(word)
            or word in RESERVED_WORDS
            or base_name(word) in WRAPPERS
        ):
            return False

    return False


def shell_script_of(words):
    """The `-c` string of a shell command, else None. A shell given a script file runs no string."""
    name = name_of(words)

    if name not in SHELLS:
        return None

    return interpreter_target(name, words[1:])[1]


def strip_flags(words, flags_with_value=()):
    index = 0

    while index < len(words) and words[index].startswith("-"):
        index += 2 if words[index] in flags_with_value else 1

    return words[index:]


def resolve(words):
    """Drops assignments, reserved words and wrappers, and returns the real command's words and any `-c` script."""

    while words:
        head = words[0]
        name = head.rsplit("/", 1)[-1]

        if ASSIGNMENT.match(head) or head in RESERVED_WORDS:
            words = words[1:]
        elif name in WRAPPERS:
            words = strip_flags(words[1:], WRAPPERS[name])
        elif name == "timeout":
            words = strip_flags(words[1:], {"-s", "-k"})[1:]
        elif name in SHELLS or name.startswith("python"):
            return interpreter_target(name, words[1:])
        else:
            break

    return words, None


def interpreter_target(name, words):
    for index, word in enumerate(words):
        if not word.startswith("-"):
            return words[index:], None

        if name in SHELLS and "c" in word[1:] and not word.startswith("--"):
            return [], words[index + 1] if index + 1 < len(words) else None

    return [], None


def is_runner(words):
    if not words:
        return False

    if words[0].rsplit("/", 1)[-1] == "lefthook":
        rest = strip_flags(words[1:])

        return bool(rest) and rest[0] == "run"

    return bool(RUNNER_PATH.search(words[0]))


def runner_in(command):
    """Returns the runner a simple command runs, directly or through `bash -c`, else an empty string."""
    words, script = resolve(command.words)

    if is_runner(words):
        return "lefthook run" if words[0].rsplit("/", 1)[-1] == "lefthook" else words[0]

    for inner in parse(script or ""):
        found = runner_in(inner)

        if found:
            return found

    return ""


def piped_runners(text):
    found = []

    for command in parse(text):
        _, script = resolve(command.words)

        if script is not None:
            found.extend(piped_runners(script))

        runner = runner_in(command)
        piped = command.operator in PIPES or command.group_piped
        redirected = command.stdout_redirected and command.operator != "|&"

        if runner and piped and not redirected:
            found.append(runner)

    return found


def main():
    try:
        payload = json.load(sys.stdin)
        command = (payload.get("tool_input") or {}).get("command") or ""
        runners = piped_runners(command) if payload.get("tool_name") == "Bash" else []
    except Exception:  # noqa: BLE001
        runners = []

    if not runners:
        print("{}")

        return

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": MESSAGE.format(runner=runners[0]),
                }
            }
        )
    )


if __name__ == "__main__":
    main()
