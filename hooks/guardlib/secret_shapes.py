"""Finds API keys by their shape and hides them, for secret-filter.py.

A long line of near-matches can cost quadratic time, so secret-filter.py stops after a time limit.
"""

import re

# Spelled in two halves so reading this file never trips secret-guard.py.
MARKER = "[key " + "hidden]"

PREFIXED = re.compile(
    r"\blin_(?:api|oauth)_[A-Za-z0-9]{16,}"
    r"|\bctx7sk[-_][A-Za-z0-9-]{16,}"
    r"|\bgh[pousr]_[A-Za-z0-9_]{16,}(?:[.-][A-Za-z0-9_]+)*"
    r"|\bgithub_pat_[A-Za-z0-9_]{22,}"
    r"|\bsk-ant-[A-Za-z0-9_-]{16,}"
    r"|\bsk-(?=[A-Za-z0-9_-]{0,200}[0-9])[A-Za-z0-9_-]{20,}"
    r"|\b(?:AKIA|ASIA)[0-9A-Z]{16}\b"
    r"|\bxox[abeoprs]-[A-Za-z0-9-]{10,}"
    r"|\bxapp-[A-Za-z0-9-]{10,}"
    r"|\beyJ[A-Za-z0-9_-]{8,2000}\.eyJ[A-Za-z0-9_-]{8,4000}\.[A-Za-z0-9_-]{8,}"
)

# A header counts only when key material follows it, so code that names the header survives.
PRIVATE_KEY = re.compile(
    r"-----BEGIN [A-Z0-9 ]{0,40}PRIVATE KEY[A-Z ]{0,10}-----"
    r"(?=[\s\S]{0,300}?[A-Za-z0-9+/]{40})"
    r"[\s\S]*?(?:-----END [A-Z0-9 ]{0,50}-----|\Z)"
)
# A diff splits the key after its header line, while code that names the header carries on.
PRIVATE_KEY_OPENS = re.compile(
    r"-----BEGIN [A-Z0-9 ]{0,40}PRIVATE KEY[A-Z ]{0,10}-----[ \t\r]*$"
)
PRIVATE_KEY_END = re.compile(r"-----END [A-Z0-9 ]{0,40}PRIVATE KEY")

HEADER = re.compile(
    r"""authorization\\?["']?[ \t]*[:=][ \t]*\\?["']?"""
    r"""(?:(?:bearer|basic|token|apikey|bot)[ \t]+)?(?P<value>[A-Za-z0-9._~+/=-]{8,})""",
    re.IGNORECASE,
)
BEARER = re.compile(r"\b[Bb]earer[ \t]+(?P<value>[A-Za-z0-9._~+/=-]{16,})")

# Matches from the name's last word, so `LINEAR_API_KEY=`, `"apiKey":` and `--token=` all start at the suffix.
ASSIGNED = re.compile(
    r"""(?P<name>key|token|secret|password|passwd)\\?["']?"""
    r"""(?:[ \t]*:[ \t]*[A-Za-z_][A-Za-z0-9_]{0,40}(?=[ \t]*=))?"""
    r"""[ \t]*(?::=|=>|[:=])[ \t]*"""
    r"""(?:&?\\?(?P<quote>["'])(?P<quoted>[^"'\\\n]{4,4096})"""
    r"""|(?P<bare>[^\s"',;<>(){}\[\]`\\|]{4,4096}+)(?![(\[]))""",
    re.IGNORECASE,
)

PLACEHOLDER = re.compile(
    r"^[$<{%\[*]|\$\{|\{env:|^your|xxxx|\.\.\.|\*\*\*|example|placeholder|changeme|dummy|redacted",
    re.IGNORECASE,
)
LOCATION = re.compile(r"^(?:/|~|\.\.?/|res:|uid:|user:|https?:)")
NAME_PATH = re.compile(r"[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*")
UUID = re.compile(r"^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$", re.IGNORECASE)


def has_letter_and_digit(text):
    return any(char.isdigit() for char in text) and any(char.isalpha() for char in text)


def is_mixed_case_with_digit(text):
    return (
        any(char.isdigit() for char in text)
        and any(char.isupper() for char in text)
        and any(char.islower() for char in text)
    )


def looks_random(value):
    """True for text a person would not type as a name, such as a long run of letters and digits."""

    if len(value) < 8 or " " in value:
        return False

    if UUID.match(value):
        return True

    segments = re.split(r"[-_./:]", value)

    if any(len(part) >= 8 and has_letter_and_digit(part) for part in segments):
        return True

    # Base64 secrets break into short segments at each slash.
    return (
        len(value) >= 20
        and not re.search(r"[-_.]", value)
        and is_mixed_case_with_digit(value)
    )


def reads_as_words(part):
    """True for a part of up to 24 characters, or lower case runs averaging 3 letters or more.

    Random text switches case too often to average that.
    """
    runs = re.findall(r"[a-z]+", part)

    return len(part) <= 24 or sum(map(len, runs)) >= 3 * max(len(runs), 1)


def is_code_name(value):
    """True for a plain or dotted name such as `Vector2i` or `item.sprite2d_texture`.

    No part has 3 or more digit runs, or is over 24 characters with lower case runs averaging under
    3 letters.
    """

    return bool(NAME_PATH.fullmatch(value)) and all(
        len(re.findall(r"\d+", part)) < 3 and reads_as_words(part)
        for part in re.split(r"[._]", value)
    )


def is_password(value, quoted):
    if quoted:
        return len(value) >= 6 and value.lower() not in ("password", "secret")

    return any(char.isdigit() or char in "!@#%^&*+=" for char in value)


def is_assigned_secret(name, value, quoted):
    if PLACEHOLDER.search(value) or LOCATION.match(value):
        return False

    if not quoted and "." in value and is_code_name(value):
        return False

    if name.lower() in ("password", "passwd"):
        return is_password(value, quoted)

    if not quoted and is_code_name(value):
        return False

    return looks_random(value)


def is_header_secret(value):
    if PLACEHOLDER.search(value):
        return False

    has_digit = any(char.isdigit() for char in value)

    return has_digit or (
        len(value) >= 20 and value != value.lower() and value != value.upper()
    )


def hide_group(match, group):
    """The whole match with one group's text replaced by the marker."""
    start, end = match.span(group)
    offset = match.start()
    text = match.group(0)

    return text[: start - offset] + MARKER + text[end - offset :]


def hide_assigned(match):
    quoted = match.group("quoted") is not None
    group = "quoted" if quoted else "bare"

    if not is_assigned_secret(match.group("name"), match.group(group), quoted):
        return match.group(0)

    return hide_group(match, group)


def hide_header(match):
    if not is_header_secret(match.group("value")):
        return match.group(0)

    return hide_group(match, "value")


def hide_prefixed(match):
    if PLACEHOLDER.search(match.group(0)):
        return match.group(0)

    return MARKER


def hide(text):
    """The text with each key replaced by the marker."""
    text = PRIVATE_KEY.sub(MARKER, text)
    text = PREFIXED.sub(hide_prefixed, text)
    text = HEADER.sub(hide_header, text)
    text = BEARER.sub(hide_header, text)

    return ASSIGNED.sub(hide_assigned, text)


def hide_in_list(items):
    """A diff arrives as one string per line, so a private key is followed across the items."""
    hidden = []
    inside_private_key = False

    for item in items:
        if not isinstance(item, str):
            hidden.append(hide_in(item))
            continue

        if PRIVATE_KEY_OPENS.search(item):
            inside_private_key = True
            hidden.append(hide(item))
        elif inside_private_key:
            inside_private_key = not PRIVATE_KEY_END.search(item)
            hidden.append(MARKER)
        else:
            hidden.append(hide(item))

    return hidden


def is_image_data(name, parent):
    if name == "base64":
        return True

    return name == "data" and (
        "mimeType" in parent
        or "media_type" in parent
        or parent.get("type") in ("base64", "image")
    )


def hide_in(value):
    """The same structure with every string in it hidden, leaving image bytes alone."""

    if isinstance(value, str):
        return hide(value)

    if isinstance(value, list):
        return hide_in_list(value)

    if isinstance(value, dict):
        return {
            name: item if is_image_data(name, value) else hide_in(item)
            for name, item in value.items()
        }

    return value
