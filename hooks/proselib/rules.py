"""The four prose rules, each finding its hits in text that markdown.py has already reduced to prose."""

import re
from dataclasses import dataclass

from proselib.markdown import GAP, prose_of

SPACE = r"(?:[ \t]+|[ \t]*\n[ \t]*)"
SNIPPET_CHARACTERS = 40

# Only a mark that ends a word is an exclamation, which leaves `!=`, `![` and `feat!:` alone.
EXCLAMATION = re.compile(rf"(?<=[A-Za-z0-9.?'”’)\]*_{GAP}])(?<!volley)!+(?=$|[\s)\]\"'”’*_])", re.IGNORECASE | re.MULTILINE)
COMMIT_TYPE = re.compile(
    r"\b(?:feat|fix|refactor|style|docs|test|chore|perf|build|ci|asset|writing|audio|tune)(?:\([^)\n]*\))?\Z"
)


def phrase(*words):
    return re.compile(r"\b" + SPACE.join(words) + r"\b", re.IGNORECASE)


FILLER = [
    (phrase("it", "is", "worth", "noting"), "Cut it and state the fact."),
    (phrase("it", "is", "important", "to", "note"), "Cut it and state the fact."),
    (phrase("in", "order", "to"), 'Write "to".'),
    (phrase("for", "the", "purposes", "of"), 'Write "for".'),
    (phrase("needless", "to", "say"), "Cut it and state the fact."),
    (phrase("at", "the", "end", "of", "the", "day"), "Cut it and state the point."),
]
# A hyphenated compound such as "Godot-managed" is an adjective, and "as handled" names GUT's and Godot's error state.
VAGUE_VERB = [
    re.compile(r"(?<![\w-])(?<!\bas )(?:handles|handled|manages|managed)(?![\w-])", re.IGNORECASE),
    phrase("deals", "with"),
    phrase("takes", "care", "of"),
]
# "handles" is a noun after one of these words or before one of those, as in "the drag handles are larger".
BEFORE_NOUN = re.compile(
    r"\b(?:the|a|an|two|three|four|both|each|these|those|its|their|no|drag|resize|corner|edge|selection|file|grab)[ \t\n]+\Z",
    re.IGNORECASE,
)
AFTER_NOUN = re.compile(r"[ \t\n]*(?:\Z|[.,;:)?]|(?:are|is|was|were|on|of|at|to|for|from|with|and|or|appear)\b)", re.IGNORECASE)
SENTENCE_START = re.compile(r"(?:\A|[.!?:]|\n[ \t]*\n|(?:\A|\n)#+[^\n]*\n|(?:\A|\n)[ \t]*(?:[-*+]|\d+[.)]|#+)(?:[ \t]+\[[ xX]\])?)[ \t\n]*\Z")
NARRATION = phrase("this", "(?:document|doc|section|spike|PR)", "(?:describes|covers|explores|explains|sets[ \t\n]+out)")


@dataclass
class Hit:
    rule: str
    line: int
    snippet: str
    advice: str


def snippet_of(text, start, end):
    """The hit with up to 40 characters either side, on one line."""
    line_start = text.rfind("\n", 0, start) + 1
    line_end = text.find("\n", end)
    line_end = len(text) if line_end < 0 else line_end

    return " ".join(text[max(line_start, start - SNIPPET_CHARACTERS) : min(line_end, end + SNIPPET_CHARACTERS)].split())


def is_noun(prose, match):
    if match.group().lower() != "handles":
        return False

    return bool(BEFORE_NOUN.search(prose[: match.start()]) or AFTER_NOUN.match(prose, match.end()))


def matches_of(prose):
    """Yields a rule name, a match and the advice for every hit."""

    for match in EXCLAMATION.finditer(prose):
        if not COMMIT_TYPE.search(prose[: match.start()]):
            yield "exclamation", match, "End the sentence with a full stop."

    for pattern, advice in FILLER:
        for match in pattern.finditer(prose):
            yield "filler", match, advice

    for pattern in VAGUE_VERB:
        for match in pattern.finditer(prose):
            if not is_noun(prose, match):
                yield "vague verb", match, 'Say what the code does, such as "saves", "clamps" or "rejects".'

    for match in NARRATION.finditer(prose):
        # Mid-sentence, "this doc covers" contrasts one document with another.
        if SENTENCE_START.search(prose[: match.start()]):
            yield "narration", match, "Cut the lead-in and state the content."


def hits_in(text):
    """Every hit in a markdown text, quoted from the text as written."""
    original = text.replace("\r\n", "\n").split("\n")
    prose = prose_of(text)
    found = []

    for rule, match, advice in matches_of(prose):
        line = prose.count("\n", 0, match.start())
        written = original[line]
        words = " ".join(match.group().split())
        column = written.find(match.group().split()[0])
        snippet = snippet_of(written, column, column + len(words)) if column >= 0 else words
        found.append(Hit(rule, line, snippet, f'"{words}": {advice}'))

    return found
