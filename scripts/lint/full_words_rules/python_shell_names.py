"""Reads the names a Python or shell file declares."""

import ast
import re
import shlex

from gd_spacing_rules.script_inserts import scan_script

from full_words_rules.tables import (
    NAME,
    NAMED_NODES,
    SH_ASSIGNMENT,
    SH_DECLARERS,
    SH_FLAG_ARGUMENTS,
    SH_FUNCTION,
    SH_KEYWORDS,
    SH_LOOP,
    SH_OPERATOR,
    SH_REDIRECT,
)


def is_self(node):
    return isinstance(node, ast.Name) and node.id == "self"


def python_names(path):
    with open(path, "rb") as handle:
        tree = ast.parse(handle.read(), path)

    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            yield node.lineno, node.name
        elif isinstance(node, ast.arg):
            yield node.lineno, node.arg
        elif isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store):
            yield node.lineno, node.id
        elif isinstance(node, ast.Attribute) and isinstance(node.ctx, ast.Store) and is_self(node.value):
            yield node.lineno, node.attr
        elif isinstance(node, ast.alias) and node.asname:
            yield node.lineno, node.asname
        elif type(node).__name__ in NAMED_NODES and node.name:
            yield node.lineno, node.name


def shell_commands(code):
    try:
        lexer = shlex.shlex(code, posix=True, punctuation_chars=True)
        lexer.whitespace_split = True
        tokens = list(lexer)
    except ValueError:
        tokens = code.split()

    command = []
    redirected = False

    for token in tokens:
        if SH_OPERATOR.fullmatch(token):
            yield command
            command = []
        elif SH_REDIRECT.fullmatch(token):
            redirected = True
        elif redirected:
            redirected = False
        else:
            command.append(token)

    yield command


def shell_command_names(command):
    while command and command[0] in SH_KEYWORDS:
        command = command[1:]

    while command and SH_ASSIGNMENT.match(command[0]):
        yield SH_ASSIGNMENT.match(command[0]).group(1)
        command = command[1:]

    if not command:
        return

    if command[0] == "printf" and "-v" in command[1:-1]:
        yield command[command.index("-v") + 1]
    elif command[0] == "getopts" and len(command) > 2:
        yield command[2]
    elif command[0] in SH_FLAG_ARGUMENTS or command[0] in SH_DECLARERS:
        yield from declared_words(command)


def declared_words(command):
    skipped = SH_FLAG_ARGUMENTS.get(command[0], set())
    words = iter(command[1:])

    for word in words:
        if word in skipped:
            next(words, None)

            continue

        match = re.match(NAME, word)

        if not word.startswith("-") and match:
            yield match.group(0)


def shell_names(path):
    with open(path) as handle:
        lines = handle.read().split("\n")

    for index, (code, inside) in enumerate(scan_script(lines, python=False)):
        if inside and not code:
            continue

        for match in SH_FUNCTION.finditer(code):
            yield index + 1, match.group(1) or match.group(2)

        for match in SH_LOOP.finditer(code):
            yield index + 1, match.group(1)

        for command in shell_commands(lines[index]):
            for name in shell_command_names(command):
                yield index + 1, name


