#!/usr/bin/env python3
"""Reject abbreviated words and American spellings in the names .gd, .js, .py and .sh files declare, so names are spelled out in full.
No file may declare a single-letter name, a loop index or lambda parameter included.
Names a file only uses, such as engine calls or names declared elsewhere, are not checked.
JavaScript is read as text, not parsed: a default value holding parentheses hides its parameter list, and a destructuring pattern reads only its top level.
The allowed short forms id, url, ui and ms are simply absent from FULL_WORDS."""

import sys

from full_words_rules.gdscript_names import gdscript_names
from full_words_rules.javascript_names import javascript_names
from full_words_rules.python_shell_names import python_names, shell_names
from full_words_rules.tables import (
    ABBREVIATIONS,
    ALLOWLIST,
    AMERICAN_WORDS,
    DUNDER,
    UNUSED_NAME,
    WORD_PARTS,
)


def words_in(name, allowed, table):
    if name in allowed:
        return []

    return [part.lower() for part in WORD_PARTS.findall(name) if part.lower() in table]


def names_in(path):
    if path.endswith(".py"):
        return ((line, name) for line, name in python_names(path) if not DUNDER.fullmatch(name))

    if path.endswith(".gd"):
        return gdscript_names(path)

    if path.endswith(".js"):
        return javascript_names(path)

    return shell_names(path)


def main(paths):
    failed = False

    for path in paths:
        allowed = ALLOWLIST[path[path.rindex(".") :]]

        for line_number, name in names_in(path):
            if len(name) == 1 and name != UNUSED_NAME:
                failed = True
                print(f"{path}:{line_number}: spell out the single-letter name `{name}` as a word")

            for word in words_in(name, allowed, ABBREVIATIONS):
                failed = True
                print(f"{path}:{line_number}: spell out `{word}` as `{ABBREVIATIONS[word]}` in `{name}`")

            for word in words_in(name, allowed, AMERICAN_WORDS):
                failed = True
                print(f"{path}:{line_number}: spell `{word}` as `{AMERICAN_WORDS[word]}` in `{name}`")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
