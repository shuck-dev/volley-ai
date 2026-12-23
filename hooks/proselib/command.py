"""Reads the titles and bodies of each `gh pr create` or `gh pr edit` in a shell command.
It splits the command with scannerlib and returns nothing for text it cannot read."""

import os
import re

from scannerlib.scanner import Scanner
from scannerlib.words import is_command_query, resolve

TITLE_FLAGS = ("--title", "-t")
BODY_FLAGS = ("--body", "-b")
FILE_FLAGS = ("--body-file", "-F")
# Commands that may run before `gh` on the same line without writing the body file it reads.
LEAVES_FILES_ALONE = {"cd", "pushd", "git"}
CHANGES_DIRECTORY = {"cd", "pushd"}
BODY_FILE_LIMIT = 200_000
MARKER = "\0heredoc"
SEPARATOR = re.compile(r"^---[ \t]*\r?$", re.MULTILINE)


class HeredocScanner(Scanner):
    """Keeps the body of each `$(cat <<EOF)`, which Scanner reads past."""

    def __init__(self, text):
        super().__init__(text)
        self.heredoc_bodies = []
        self.substitutions = {}

    def skip_heredoc_bodies(self):
        delimiters = list(self.heredoc_delimiters)
        start = self.position
        super().skip_heredoc_bodies()

        if len(delimiters) != 1:
            return

        lines = self.text[start : self.position].removesuffix("\n").split("\n")

        if lines[-1].lstrip("\t") == delimiters[0]:
            self.heredoc_bodies.append("\n".join(lines[:-1]))

    def scan_substitution(self):
        first_command, first_body = len(self.commands), len(self.heredoc_bodies)
        placeholder = super().scan_substitution()
        inner = self.commands[first_command:]
        bodies = self.heredoc_bodies[first_body:]

        if [command.words for command in inner] != [["cat"]] or len(bodies) != 1:
            return placeholder

        marker = f"{MARKER}{len(self.substitutions)}\0"
        self.substitutions[marker] = bodies[0]

        return marker


def flag_value(words, index, flags):
    """The value of one of the flags at this word, attached or as the next word, else None."""
    word = words[index]
    long_flag, short_flag = flags

    if word in flags:
        return words[index + 1] if index + 1 < len(words) else None

    if word.startswith(f"{long_flag}="):
        return word[len(long_flag) + 1 :]

    if word.startswith(short_flag) and not word.startswith("--"):
        return word[len(short_flag) :].removeprefix("=")

    return None


def literal(value, substitutions):
    """The text a word stands for, or None when the shell would build it at run time."""

    if value in substitutions:
        return substitutions[value]

    if value.startswith("$") or MARKER in value:
        return None

    return value


def file_text(path, directory):
    path = os.path.join(directory, os.path.expanduser(path))

    try:
        if not os.path.isfile(path) or os.path.getsize(path) > BODY_FILE_LIMIT:
            return None

        with open(path, encoding="utf-8") as body:
            return body.read()
    except (OSError, UnicodeDecodeError):
        return None


def readable_body_file(value, command_text, earlier, directory):
    """The body file's text, or None when this command line may change the file or move away from it."""

    if "$" in value or value == "-" or command_text.count(value) != 1:
        return None

    if any(words[:1] and words[0] not in LEAVES_FILES_ALONE or redirected for words, redirected in earlier):
        return None

    moved = any(words[:1] and words[0] in CHANGES_DIRECTORY for words, _ in earlier)

    if not os.path.isabs(os.path.expanduser(value)) and (moved or not directory):
        return None

    return file_text(value, directory or "/")


def pull_request_texts(command_text, directory=""):
    """Yields a ("title" or "body", text) pair for each text a `gh pr` command would post."""
    scanner = HeredocScanner(command_text)
    scanner.scan()
    earlier = []

    for command in scanner.commands:
        words, script = resolve(command.words)

        if script is not None:
            yield from pull_request_texts(script, directory)

        if not is_command_query(command.words) and words[:2] == ["gh", "pr"] and words[2:3] in (["create"], ["edit"]):
            yield from texts_of(words[3:], words[2] == "edit", scanner.substitutions, command_text, earlier, directory)

        # The `cat` inside a heredoc substitution writes nothing.
        if words != ["cat"]:
            earlier.append((words, command.stdout_redirected))


def texts_of(words, is_edit, substitutions, command_text, earlier, directory):
    for index in range(len(words)):
        title = flag_value(words, index, TITLE_FLAGS)

        if title is not None and literal(title, substitutions) is not None:
            yield "title", literal(title, substitutions)

        body = flag_value(words, index, BODY_FLAGS)
        body = None if body is None else literal(body, substitutions)
        path = flag_value(words, index, FILE_FLAGS)

        if path is not None:
            body = readable_body_file(path, command_text, earlier, directory)

        if body is None:
            continue

        # An edited PR may be dependabot's, whose own text sits below a `---` line.
        yield "body", SEPARATOR.split(body)[0] if is_edit else body
