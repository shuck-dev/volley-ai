"""Whether a message holds a quote, and which of a day's messages comes closest to one."""

import re
from difflib import SequenceMatcher

ELLIPSIS = re.compile(r"\.{3,}|…")
ADDED_STOP = re.compile(r"(?<=\w)[.,]\Z")
# A shorter piece beside a `...` is found in almost any message.
SEGMENT_WORDS = 3
SHOWN_CHARACTERS = 300


def whole_words(fragment):
    """A pattern finding the fragment without cutting a word, so not `can` in `can't` or `3` in `3.5`."""
    start = r"(?<!\w)(?<!\w['’])" if re.match(r"\w", fragment) else ""
    start += r"(?<!\d[.,])" if re.match(r"\d", fragment) else ""
    end = r"(?!['’]?\w)(?![.,]\d)" if re.search(r"\w\Z", fragment) else ""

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

    # A writer closes a quote with a full stop or comma he never typed.
    quote = ADDED_STOP.sub("", quote)

    if whole_words(quote).search(message):
        return True

    if not ELLIPSIS.search(quote):
        return False

    pieces = [piece.strip() for piece in ELLIPSIS.split(quote) if piece.strip()]
    long_enough = all(len(plain_words(piece)) >= SEGMENT_WORDS for piece in pieces)

    return long_enough and holds_in_order(message, pieces)


def plain_words(text):
    return re.findall(r"\w+(?:['’]\w+)*", text.lower())


def closeness(quote, message):
    """The longest run of words the two share, then how alike they are overall."""
    matcher = SequenceMatcher(None, plain_words(quote), plain_words(message), autojunk=False)

    return matcher.find_longest_match().size, matcher.ratio()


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
    """What to paste from the message nearest the quote, or None when none shares two words and half of it in a row."""

    if not messages:
        return None

    nearest = max(messages, key=lambda message: closeness(quote, message))
    shared_run, _ = closeness(quote, nearest)

    if shared_run < max(2, len(plain_words(quote)) / 2):
        return None

    return excerpt(quote, nearest)
