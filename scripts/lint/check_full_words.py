#!/usr/bin/env python3
"""Reject abbreviated words and American spellings in the names .gd, .js, .py and .sh files declare, so names are spelled out in full.
No file may declare a single-letter name, a loop index or lambda parameter included.
Names a file only uses, such as engine calls or names declared elsewhere, are not checked.
JavaScript is read as text, not parsed: a default value holding parentheses hides its parameter list, and a destructuring pattern reads only its top level.
The allowed short forms id, url, ui and ms are simply absent from FULL_WORDS."""

import ast
import bisect
import re
import shlex
import sys
from pathlib import Path

from check_gd_spacing import scan_script

FULL_WORDS = {
    "arr": "array",
    "attr": "attribute",
    "btn": "button",
    "buf": "buffer",
    "cfg": "configuration",
    "cnt": "count",
    "cmd": "command",
    "ctrl": "control",
    "ctx": "context",
    "cur": "current",
    "curr": "current",
    "cwd": "working_directory",
    "dict": "dictionary",
    "dst": "destination",
    "elem": "element",
    "err": "error",
    "hdr": "header",
    "idx": "index",
    "init": "initial",
    "len": "length",
    "msg": "message",
    "num": "number",
    "obj": "object",
    "param": "parameter",
    "pdl": "paddle",
    "pid": "process_id",
    "pos": "position",
    "prev": "previous",
    "ptr": "pointer",
    "ref": "reference",
    "src": "source",
    "str": "string",
    "tmp": "temporary",
    "val": "value",
    "vel": "velocity",
}
BRITISH_DICTIONARY = Path(__file__).with_name("dictionary_en_gb.txt")
AMERICAN_WORDS = dict(line.split("->") for line in BRITISH_DICTIONARY.read_text().splitlines() if "->" in line)
ABBREVIATIONS = {word: full for short, full in FULL_WORDS.items() for word in (short, short + "s")}

# Names a file must declare as the engine spells them.
ENGINE_NAMES = {
    "_init",
    "_initialize",
}

# Game names that predate this check, kept until a gdscript-implementer pass spells them out.
LEGACY_GDSCRIPT_NAMES = {
    "_assemble_save_dict",
    "_dispatch_save_dict",
    "_init_position_buffer",
    "_shape_idx",
    "_to_typed_int_dict",
    "_to_typed_string_name_dict",
    "apply_save_dict",
    "ARC_COLOR",
    "arc_idx",
    "btn",
    "curr_sz",
    "dict",
    "err",
    "name_str",
    "params",
    "pos_delta",
    "read_dict",
    "screen_pos",
    "slice_dict",
    "test_partners_cleared_dict_round_trip_keeps_fields_empty",
    "to_save_dict",
    "world_pos",
}

UNUSED_NAME = "_"

ALLOWLIST = {
    ".gd": ENGINE_NAMES | LEGACY_GDSCRIPT_NAMES,
    ".js": set(),
    ".py": set(),
    ".sh": set(),
}

WORD_PARTS = re.compile(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+|\d+")
NAMED_NODES = {"ExceptHandler", "MatchAs", "MatchStar", "TypeVar", "ParamSpec", "TypeVarTuple"}
DUNDER = re.compile(r"__\w+__")
NAME = r"[A-Za-z_]\w*"
GD_VALUE = re.compile(rf"\b(?:var|const)\s+({NAME})")
GD_LOOP = re.compile(rf"\bfor\s+({NAME})")
GD_TYPE = re.compile(rf"\b(?:class_name|class)\s+({NAME})")
GD_ENUM = re.compile(rf"\benum\s*({NAME})?\s*\{{([^}}]*)\}}")
GD_ACCESSOR = re.compile(r"(?:^|[:,])[ \t]*set\s*\(", re.MULTILINE)
GD_CALLABLE = re.compile(rf"\b(func|signal)\s*({NAME})?\s*\(")
SH_ASSIGNMENT = re.compile(rf"({NAME})(?:\[[^\]]*\])?\+?=")
SH_REDIRECT = re.compile(r"[<>&]+")
SH_OPERATOR = re.compile(r"[;&|()]+")
SH_KEYWORDS = {"if", "elif", "then", "else", "do", "while", "until", "!", "{", "time"}
SH_DECLARERS = {"local", "declare", "typeset", "readonly", "export"}
SH_FLAG_ARGUMENTS = {
    "read": {"-p", "-d", "-n", "-N", "-t", "-u", "-i"},
    "mapfile": {"-d", "-n", "-O", "-s", "-u", "-C", "-c"},
    "readarray": {"-d", "-n", "-O", "-s", "-u", "-C", "-c"},
}
SH_FUNCTION = re.compile(rf"(?:^|[;&|(]\s*)(?:function\s+)?({NAME})\s*\(\s*\)|\bfunction\s+({NAME})")
SH_LOOP = re.compile(rf"\bfor\s+({NAME})\s+in\b")
JS_DECLARATION = re.compile(r"\b(?:const|let|var)(?:\s+|(?=[\[{]))")
JS_TYPE = re.compile(rf"\b(?:class|function)\s*\*?\s*({NAME})")
JS_PARAMETERS = re.compile(r"(?:\bfunction\b\s*\*?\s*\w*\s*|\bcatch\s*)\(([^()]*)\)\s*\{|\(([^()]*)\)\s*=>")
JS_BARE_ARROW = re.compile(rf"(?<![\w.)\]])({NAME})\s*=>")
JS_METHOD = re.compile(rf"^[ \t]*(?:(?:async|static|get|set)\s+)*\*?({NAME})\s*\(([^()]*)\)\s*\{{", re.MULTILINE)
JS_NOT_METHODS = {"if", "for", "while", "switch", "catch", "function", "return"}
JS_REGEX_PRECEDERS = "(,=:[!&|?{};+-*%<>~^"
JS_REGEX_AFTER_WORD = re.compile(r"\b(?:return|typeof|case)$")
JS_TAIL_LENGTH = 16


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


def pattern_names(text):
    for piece in split_top_level(text):
        piece = piece.split("=", 1)[0]
        match = re.search(rf"({NAME})\s*$", piece)

        if match:
            yield match.group(1)


def blanked(text):
    return re.sub(r"[^\n]", " ", text)


def starts_regex(code_before):
    stripped = code_before.rstrip()

    return not stripped or stripped[-1] in JS_REGEX_PRECEDERS or JS_REGEX_AFTER_WORD.search(stripped) is not None


def literal_end(source, start, closer, multiline=False, is_regex=False):
    in_class = False
    index = start + 1

    while index < len(source):
        character = source[index]

        if character == "\\":
            index += 2
            continue

        if character == "\n" and not multiline:
            return None if is_regex else index

        if is_regex and character == "[":
            in_class = True
        elif is_regex and character == "]":
            in_class = False
        elif character == closer and not in_class:
            return index + 1

        index += 1

    return None if is_regex else len(source)


def javascript_token_end(source, start, code_before):
    opener = source[start]
    pair = source[start : start + 2]

    if pair == "//":
        newline = source.find("\n", start)

        return len(source) if newline == -1 else newline

    if pair == "/*":
        end = source.find("*/", start + 2)

        return len(source) if end == -1 else end + 2

    if opener in "\"'":
        return literal_end(source, start, opener)

    if opener == "`":
        return literal_end(source, start, opener, multiline=True)

    if opener == "/" and starts_regex(code_before):
        return literal_end(source, start, opener, is_regex=True)

    return None


def javascript_code(source):
    cleaned = []
    tail = ""
    index = 0

    while index < len(source):
        end = javascript_token_end(source, index, tail)

        if end is None:
            piece = source[index]
            end = index + 1
        elif source.startswith(("//", "/*"), index):
            piece = blanked(source[index:end])
        else:
            literal = source[index:end]
            piece = literal[0] + blanked(literal[1:-1]) + literal[-1:] if len(literal) > 1 else literal

        cleaned.append(piece)
        tail = (tail + piece)[-JS_TAIL_LENGTH:]
        index = end

    return "".join(cleaned)


def declaration_end(code, start):
    depth = 0
    last_significant = ""

    for index in range(start, len(code)):
        character = code[index]

        if character in "([{":
            depth += 1
        elif character in ")]}":
            depth -= 1

            if depth < 0:
                return index
        elif depth == 0 and (character == ";" or (character == "\n" and last_significant != ",")):
            return index

        if not character.isspace():
            last_significant = character

    return len(code)


def declared_names(code, start):
    offset = start

    for piece in split_top_level(code[start : declaration_end(code, start)]):
        stripped = piece.lstrip()
        piece_offset = offset + len(piece) - len(stripped)

        if stripped[:1] in ("[", "{"):
            inside = stripped[1:]
            closer = "]" if stripped[0] == "[" else "}"
            closing = inside.find(closer)

            for name in pattern_names(inside if closing == -1 else inside[:closing]):
                yield piece_offset, name
        else:
            match = re.match(NAME, stripped)

            if match:
                yield piece_offset, match.group(0)

        offset += len(piece) + 1


def located_parameters(text, start):
    for name in parameter_names(text):
        yield start + re.search(rf"\b{name}\b", text).start(), name


def javascript_code_names(code):
    for match in JS_DECLARATION.finditer(code):
        yield from declared_names(code, match.end())

    for pattern in (JS_TYPE, JS_BARE_ARROW):
        for match in pattern.finditer(code):
            yield match.start(1), match.group(1)

    for match in JS_PARAMETERS.finditer(code):
        group = 1 if match.group(1) is not None else 2

        yield from located_parameters(match.group(group), match.start(group))

    for match in JS_METHOD.finditer(code):
        if match.group(1) not in JS_NOT_METHODS:
            yield match.start(1), match.group(1)

            yield from located_parameters(match.group(2), match.start(2))


def javascript_names(path):
    with open(path) as handle:
        code = javascript_code(handle.read())

    reported = set()

    for offset, name in sorted(javascript_code_names(code)):
        line_number = code.count("\n", 0, offset) + 1

        if (line_number, name) not in reported:
            reported.add((line_number, name))
            yield line_number, name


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
