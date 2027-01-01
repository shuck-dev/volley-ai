"""Reads the words of a simple command: its name, wrappers, flags and the script a shell or interpreter runs."""

from scannerlib.scanner import (
    ASSIGNMENT,
    RESERVED_WORDS,
    SHELLS,
    TIMEOUT_VALUE_FLAGS,
    WRAPPERS,
)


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
            words = strip_flags(words[1:], TIMEOUT_VALUE_FLAGS)[1:]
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
