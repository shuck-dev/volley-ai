"""Splits a shell command line into simple commands, through quotes, substitutions, groups and heredocs."""

import re
from dataclasses import dataclass, field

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
TIMEOUT_VALUE_FLAGS = {"-s", "--signal", "-k", "--kill-after"}
SHELLS = {"bash", "sh", "zsh", "dash"}
PIPES = {"|", "|&"}
WHITESPACE = " \t"


@dataclass
class Command:
    words: list
    stdout_redirected: bool
    operator: str
    group_piped: bool = False
    inputs: list = field(default_factory=list)


@dataclass
class Builder:
    """The simple command being read, one character at a time."""

    heredoc_delimiters: list
    words: list = field(default_factory=list)
    buffer: str = ""
    has_word: bool = False
    stdout_redirected: bool = False
    redirect: tuple = None
    inputs: list = field(default_factory=list)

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
        elif kind == "input":
            self.inputs.append(word)
        elif kind == "stdout" and not (duplicates and word == "1"):
            self.stdout_redirected = True

    def start_redirect(self, kind, duplicates=False):
        self.end_word()
        self.redirect = (kind, duplicates)

    def is_empty(self):
        return not self.words and not self.has_word


class Scanner:
    def __init__(self, text):
        self.text = text
        self.position = 0
        self.commands = []
        self.heredoc_delimiters = []
        self.closed_group_start = None
        self.brace_starts = []

    def scan(self, closer=None):
        """Reads commands until the closing parenthesis of a substitution, or the end of the text."""
        builder = Builder(self.heredoc_delimiters)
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
                builder.start_redirect("input")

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
            Command(
                builder.words,
                builder.stdout_redirected,
                operator or "",
                inputs=builder.inputs,
            )
        )
        builder.words, builder.inputs = [], []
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
