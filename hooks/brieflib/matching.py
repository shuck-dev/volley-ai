"""Whether a message holds a quote, and which of a day's messages comes closest to one."""

import re
from difflib import SequenceMatcher

ELLIPSIS = re.compile(r"\.{3,}|…")
# A shorter piece beside a `...` is found in almost any message.
SEGMENT_WORDS = 3
SHOWN_CHARACTERS = 300


def whole_words(fragment):
    """A pattern finding the fragment without cutting a word, `can` out of `can't` included."""
    start = r"(?<!\w)(?<!\w['’])" if fragment[0].isalnum() else ""
    end = r"(?!['’]?\w)" if fragment[-1].isalnum() else ""

    return re.compile(start + re.escape(fragment) + end)


def holds_in_order(message, pieces):
    position = 0

    for piece in pieces:
        found = whole_words(piece).search(message, position)

        if not found:
            return False

        position = found.end()

    return True


def holds(message, quote):
    """Whether the quote is in the message, whole or as long enough pieces around each `...`."""

    # A bare `...` quotes nothing, even where a message has one.
    if not plain_words(quote):
        return False

    if whole_words(quote).search(message):
        return True

    if not ELLIPSIS.search(quote):
        return False

    pieces = [piece.strip() for piece in ELLIPSIS.split(quote) if piece.strip()]
    long_enough = all(len(piece.split()) >= SEGMENT_WORDS for piece in pieces)

    return bool(pieces) and long_enough and holds_in_order(message, pieces)


def plain_words(text):
    return re.findall(r"\w+(?:['’]\w+)*", text.lower())


def closeness(quote, message):
    matcher = SequenceMatcher(None, plain_words(quote), plain_words(message), autojunk=False)
    shared = sum(block.size for block in matcher.get_matching_blocks())

    return shared, matcher.ratio()


def excerpt(quote, message):
    """The message, or the stretch of a long one that lines up with the quote."""

    if len(message) <= SHOWN_CHARACTERS:
        return message

    words = message.split()
    matcher = SequenceMatcher(None, quote.lower().split(), message.lower().split(), autojunk=False)
    match = matcher.find_longest_match()
    start = max(match.b - match.a, 0)
    end = start + 1

    while end < len(words) and len(" ".join(words[start : end + 1])) <= SHOWN_CHARACTERS:
        end += 1

    return " ".join(words[start:end])


def closest(quote, messages):
    """What to paste from the message nearest the quote, or None when there is no message."""

    if not messages:
        return None

    return excerpt(quote, max(messages, key=lambda message: closeness(quote, message)))
