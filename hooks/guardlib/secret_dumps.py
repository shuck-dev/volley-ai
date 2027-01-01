"""Judges what secret-guard.py refuses: a whole dump of a file that holds keys, or of the environment."""

import fnmatch
import os
import re

from scannerlib.scanner import PIPES, RESERVED_WORDS, WRAPPERS, parse
from scannerlib.words import base_name, is_command_query, resolve, strip_flags

PROTECTED = (
    "~/.claude/settings.json",
    "~/.claude.json",
    "~/.config/opencode/opencode.json",
    "~/.config/freesound/credentials",
)

# A Read or head of more lines than this counts as the whole file.
MOST_LINES = 200
MOST_BYTES = 4000

PRINTERS = {
    "cat", "tac", "nl", "bat", "batcat", "less", "more", "xxd", "od", "hexdump", "strings",  # codespell:ignore od
    "base64", "sort", "uniq", "rev", "column", "fold", "paste", "tee", "json.tool",
}  # fmt: skip
WHOLE_FILTERS = {".", ".[]", "..", ".?", "to_entries", "tostream"}
MATCH_EVERYTHING = {"", ".", ".*", "^", "$"}

# A substitution stored in a variable is not printed.
# The name must start a word, so `"k=$(...)"` stays a printed string.
CAPTURED = re.compile(r"""(?<![^\s;&|(])[A-Za-z_]\w*="?\$\([^()]*\)"?""")


def full_path(word, working_directory):
    word = word.replace("${HOME}", "~").replace("$HOME", "~")

    return os.path.normpath(os.path.join(working_directory, os.path.expanduser(word)))


def glob_matches(pattern, path):
    """Matches one path segment at a time, so `*` stays inside its folder and skips dotfiles."""
    wanted, parts = pattern.split("/"), path.split("/")

    return len(wanted) == len(parts) and all(
        fnmatch.fnmatchcase(part, piece) and (part[:1] != "." or piece[:1] == ".")
        for piece, part in zip(wanted, parts)
    )


def protected_file(word, working_directory, searches_folders=False):
    """The protected file a word names, or None."""
    path = full_path(word, working_directory)

    for listed in PROTECTED:
        target = os.path.expanduser(listed)
        real = os.path.realpath(target)

        if os.path.realpath(path) == real or glob_matches(path, target):
            return listed

        if searches_folders and target.startswith(path.rstrip("/") + "/"):
            return listed

    return None


def plain_words(words, flags_with_value=()):
    """The arguments that are neither flags nor a flag's value."""
    found = []
    index = 0

    while index < len(words):
        if words[index].startswith("-") and words[index] != "-":
            index += 2 if words[index] in flags_with_value else 1
            continue

        found.append(words[index])
        index += 1

    return found


def head_or_tail(name, args):
    """The files a head or tail prints whole, or None when it prints part of them."""
    text = " ".join(args)
    count = re.search(r"(?:^| )(?:-n ?|--lines[= ]|-c ?|--bytes[= ]|-)([+-]?\d+)", text)
    whole = False

    if count:
        number = count.group(1)
        most = MOST_BYTES if re.search(r"(^| )(-c|--bytes)", text) else MOST_LINES
        from_start = number in ("+0", "+1") and name == "tail"
        all_but_none = number == "-0" and name == "head"
        whole = from_start or all_but_none or (name == "head" and int(number) > most)
        whole = whole or (
            name == "tail" and number[0] not in "+-" and int(number) > most
        )

    return plain_words(args, ("-n", "-c", "--lines", "--bytes")) if whole else None


def query_tool(name, args):
    """jq and yq print the whole file with no filter, or one that keeps everything."""

    if name == "yq" and args[:1] in (["e"], ["eval"]):
        args = args[1:]

    rest = jq_operands(args)

    if not rest:
        return []

    return rest[1:] if rest[0].replace(" ", "") in WHOLE_FILTERS else None


def jq_operands(args):
    """The filter and files of a jq or yq, without flags and their values."""
    rest = []
    index = 0

    while index < len(args):
        if args[index] in ("--arg", "--argjson", "--slurpfile", "--rawfile"):
            index += 3
        elif args[index] == "--indent":
            index += 2
        elif args[index].startswith("-") and args[index] != "-":
            index += 1
        else:
            rest.append(args[index])
            index += 1

    return rest


def script_and_files(args, flags_with_value):
    """The patterns or scripts of a grep or sed, given by `-e` or as the first word, and its files."""
    rest = plain_words(args, flags_with_value)
    scripts = [args[index + 1] for index, arg in enumerate(args[:-1]) if arg == "-e"]

    if scripts:
        return scripts, rest

    return rest[:1], rest[1:]


def search_tool(name, args):
    """grep and rg print everything when the pattern matches every line."""

    if any(re.match(r"-[a-zA-Z]*[clLq]", arg) for arg in args):
        return None

    patterns, rest = script_and_files(args, ("-e", "-f", "-A", "-B", "-C", "-m"))

    return rest if patterns and patterns[0] in MATCH_EVERYTHING else None


def stream_editor(args):
    if any(arg.startswith(("-i", "--in-place")) for arg in args):
        return None

    quiet = any(re.match(r"-[a-zA-Z]*n|--quiet|--silent", arg) for arg in args)
    scripts, rest = script_and_files(args, ("-e", "-f"))
    script = "".join(scripts).replace(" ", "")

    if quiet:
        return rest if script in ("p", "1,$p") else None

    return None if re.fullmatch(r"\d+q", script) else rest


def awk_tool(args):
    rest = plain_words(args, ("-F", "-v", "-f"))
    program = rest[0].replace(" ", "") if rest else ""

    return rest[1:] if program in ("1", "{print}", "{print$0}") else None


def printed_whole(words):
    """The file arguments a command prints whole, an empty list for its stdin, or None for a part."""
    name, args = base_name(words[0]), words[1:]

    if name in PRINTERS:
        return plain_words(args)

    if name in ("head", "tail"):
        return head_or_tail(name, args)

    if name in ("jq", "yq"):
        return query_tool(name, args)

    if name in ("grep", "egrep", "fgrep", "rg"):
        return search_tool(name, args)

    if name == "sed":
        return stream_editor(args)

    if name in ("awk", "gawk", "mawk"):
        return awk_tool(args)

    return None


def is_narrowed_later(scanner_commands, index):
    """True when a later stage of the pipe keeps only part of the text."""

    while scanner_commands[index].operator in PIPES and index + 1 < len(
        scanner_commands
    ):
        index += 1
        words, _ = resolve(scanner_commands[index].words)

        if words and printed_whole(words) is None:
            return True

    return False


def dumps_environment(words):
    """True for `env`, `printenv`, bare `set` and the `export` or `declare` listings."""

    while words and (
        re.match(r"[A-Za-z_]\w*=", words[0])
        or words[0] in RESERVED_WORDS
        or base_name(words[0]) in WRAPPERS.keys() - {"env"}
    ):
        words = strip_flags(words[1:], WRAPPERS.get(base_name(words[0]), ()))

    if not words:
        return False

    name, args = base_name(words[0]), words[1:]

    if name == "env":
        return all(
            re.match(r"-|[A-Za-z_]\w*=", arg) or args[index - 1 : index] == ["-u"]
            for index, arg in enumerate(args)
        )

    if name == "printenv":
        return not plain_words(args)

    if name == "set":
        return not args

    if name in ("export", "declare", "typeset"):
        return all(re.fullmatch(r"-[px]+", arg) for arg in args)

    return False


def dumped_in(command_line, working_directory):
    """What the command line prints whole: a protected file's name, "the environment" or None."""
    commands = parse(CAPTURED.sub("captured=1", command_line))

    for index, command in enumerate(commands):
        if not command.words or is_command_query(command.words):
            continue

        hidden_from_output = (
            command.stdout_redirected
            or command.group_piped
            or is_narrowed_later(commands, index)
        )

        if dumps_environment(command.words):
            if not hidden_from_output:
                return "the environment"

            continue

        words, script = resolve(command.words)

        if script is not None:
            found = dumped_in(script, working_directory)

            if found:
                return found

        if not words:
            continue

        if words[0] == "cd" and len(words) > 1:
            working_directory = full_path(words[1], working_directory)
            continue

        files = printed_whole(words)

        if files is None or hidden_from_output:
            continue

        recursive = base_name(words[0]) == "rg" or any(
            re.match(r"-[a-zA-Z]*[rR]|--recursive", word) for word in words[1:]
        )

        for word in files + command.inputs:
            found = protected_file(word, working_directory, recursive)

            if found:
                return found

    return None


def read_dumps(tool_input, working_directory):
    """The protected file a Read would show whole, or None."""
    limit = tool_input.get("limit")
    offset = tool_input.get("offset") or 0

    partial = (limit is not None and int(limit) <= MOST_LINES) or int(offset) > 1

    return (
        None
        if partial
        else protected_file(tool_input.get("file_path") or "", working_directory)
    )
