"""Blanks every part of a markdown text that is not prose we wrote, keeping each line in its place.
Anything doubtful is blanked too, since a missed hit costs less than a false one."""

import re

# Stands where text was removed, so the words either side of it never join into a phrase.
GAP = "§"

FENCE = re.compile(r"^[ \t]*(?:(?:[-*+]|\d+[.)])[ \t]+)?(`{3,}|~{3,})")
QUOTE_LINE = re.compile(r"^[ \t]*(?:(?:[-*+]|\d+[.)])[ \t]+)?>")
LIST_ITEM = re.compile(r"^[ \t]*(?:[-*+]|\d+[.)])[ \t]")
INDENTED = re.compile(r"^(?: {4}|\t)")
REFERENCE_DEFINITION = re.compile(r"^[ \t]*\[[^\]]+\]:")

NOT_PROSE = re.compile(
    r"<!--.*?(?:-->|\Z)"
    r"|<(pre|code|blockquote|script|style|q)\b[^>]*>.*?(?:</\1\s*>|\Z)"
    r"|(?<!`)(`+)(?!`)(?:(?!\n[ \t]*\n).)+?(?<!`)\2(?!`)"
    r"|!\[[^\]]*\](?:\([^)\n]*\)|\[[^\]\n]*\])"
    r"|(?<=\])\((?:[^()\n]|\([^()\n]*\))*\)"
    r"|<[A-Za-z/!][^<>\n]*>"
    r"|(?:\b[a-z][a-z0-9+.-]*://|\bwww\.)[^\s<>)\]]*[^\s<>)\]!.,]",
    re.DOTALL | re.IGNORECASE,
)
DOUBLE_QUOTED = re.compile(r'"[^"]*"|“[^“”]*”')
SINGLE_QUOTED = re.compile(r"(?<!\w)'(?=\S)[^'\n]*?(?<=\S)'(?!\w)|‘[^\n]*?’(?!\w)")
PARAGRAPH_BREAK = re.compile(r"(\n[ \t]*\n)")


def blank(match):
    return GAP + "\n" * match.group().count("\n")


def blank_block_lines(text):
    """Empties fenced, indented and quoted lines, and reference link definitions."""
    kept = []
    fence = ""
    quoting = False
    indented = False
    previous = ""

    for line in text.split("\n"):
        marker = FENCE.match(line)

        if fence:
            if marker and marker[1].startswith(fence) and not line[marker.end() :].strip():
                fence = ""

            kept.append("")
            continue

        indented = bool(INDENTED.match(line)) and not LIST_ITEM.match(line) and (indented or not previous.strip())
        # A line under a quote with no blank between them is still part of the quote.
        quoting = bool(QUOTE_LINE.match(line)) or (quoting and bool(line.strip()) and not LIST_ITEM.match(line))
        previous = line

        if marker:
            fence = marker[1]
            kept.append("")
        elif quoting or indented or REFERENCE_DEFINITION.match(line):
            kept.append("")
        else:
            kept.append(line)

    return "\n".join(kept)


def blank_quoted(paragraph):
    """A paragraph with an unpaired double quote is emptied, as its quoted part cannot be told apart."""

    if paragraph.count('"') % 2 or paragraph.count("“") != paragraph.count("”"):
        return "\n" * paragraph.count("\n")

    return SINGLE_QUOTED.sub(blank, DOUBLE_QUOTED.sub(blank, paragraph))


def prose_of(text):
    text = blank_block_lines(text.replace("\r\n", "\n"))
    text = NOT_PROSE.sub(blank, text)

    return "".join(blank_quoted(part) for part in PARAGRAPH_BREAK.split(text))
