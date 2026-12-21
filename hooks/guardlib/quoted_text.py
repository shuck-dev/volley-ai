"""Reads the words and quotes of a command segment: the first path word, text outside quotes, expansions."""

import re

PATH_WORD = re.compile(
    r"""\s*(?:-[-A-Za-z0-9]+\s+)*("[^"]*"|'[^']*'|[^\s;&|()]+)""", re.ASCII
)


def first_path_word(text):
    """The first path word of a command, quotes removed and a leading option skipped."""
    match = PATH_WORD.match(text)

    if not match:
        return ""
    token = match.group(1)

    if len(token) >= 2 and token[0] == token[-1] and token[0] in "\"'":
        return token[1:-1]

    return token


def without_quoted_text(text):
    """The text with every quoted span and backslash escape removed."""
    kept = []
    quote = ""
    escaped = False

    for char in text:
        if escaped:
            escaped = False
        elif quote:
            quote = "" if char == quote else quote
        elif char == "\\":
            escaped = True
        elif char in "'\"":
            quote = char
        else:
            kept.append(char)

    return "".join(kept)


def has_unresolvable_text(text):
    """True when the text holds an expansion or a heredoc the walk cannot resolve."""

    return "$" in text or "`" in text or "<<" in text
