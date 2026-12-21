"""Reads the names a JavaScript file declares, as text."""

import re

from full_words_rules.gdscript_names import parameter_names, split_top_level
from full_words_rules.tables import (
    JS_BARE_ARROW,
    JS_DECLARATION,
    JS_METHOD,
    JS_NOT_METHODS,
    JS_PARAMETERS,
    JS_REGEX_AFTER_WORD,
    JS_REGEX_PRECEDERS,
    JS_TAIL_LENGTH,
    JS_TYPE,
    NAME,
)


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

