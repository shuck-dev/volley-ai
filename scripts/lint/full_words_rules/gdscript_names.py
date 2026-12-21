"""Reads the names a GDScript file declares."""

import bisect
import re

from gd_spacing_rules.script_inserts import scan_script

from full_words_rules.tables import (
    GD_ACCESSOR,
    GD_CALLABLE,
    GD_ENUM,
    GD_LOOP,
    GD_TYPE,
    GD_VALUE,
    NAME,
)


def split_top_level(text):
    pieces = []
    depth = 0
    start = 0

    for index, character in enumerate(text):
        if character in "([{":
            depth += 1
        elif character in ")]}":
            depth -= 1
        elif character == "," and depth == 0:
            pieces.append(text[start:index])
            start = index + 1

    pieces.append(text[start:])

    return pieces


def parameter_names(text):
    for piece in split_top_level(text):
        match = re.match(rf"\s*(?:\.\.\.)?\s*({NAME})", piece)

        if match:
            yield match.group(1)


def closing_parenthesis(text, start):
    depth = 1

    for index in range(start, len(text)):
        if text[index] == "(":
            depth += 1
        elif text[index] == ")":
            depth -= 1

            if depth == 0:
                return index

    return len(text)


def gdscript_names(path):
    with open(path) as handle:
        lines = handle.read().split("\n")

    code = [line for line, _ in scan_script(lines, python=True)]
    text = "\n".join(code)
    starts = [0]

    for line in code:
        starts.append(starts[-1] + len(line) + 1)

    def line_of(offset):
        return bisect.bisect_right(starts, offset)

    for pattern in (GD_VALUE, GD_LOOP, GD_TYPE):
        for match in pattern.finditer(text):
            yield line_of(match.start(1)), match.group(1)

    for match in GD_ENUM.finditer(text):
        if match.group(1):
            yield line_of(match.start(1)), match.group(1)

        offset = match.start(2)

        for member in split_top_level(match.group(2)):
            name = re.match(rf"\s*({NAME})", member)

            if name:
                yield line_of(offset + name.start(1)), name.group(1)

            offset += len(member) + 1

    for match in GD_ACCESSOR.finditer(text):
        end = closing_parenthesis(text, match.end())

        if not text[end + 1 :].lstrip(" \t").startswith(":"):
            continue

        for name in parameter_names(text[match.end() : end]):
            yield line_of(match.end()), name

    for match in GD_CALLABLE.finditer(text):
        if match.group(2):
            yield line_of(match.start(2)), match.group(2)

        end = closing_parenthesis(text, match.end())

        for name in parameter_names(text[match.end() : end]):
            yield line_of(match.end()), name


