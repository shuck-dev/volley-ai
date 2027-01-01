"""The patterns and line helpers the GDScript blank-line rules share."""

import re

SPACED = re.compile(r"^\s+(if|for|while|match|return|await)\b")
AWAIT = re.compile(r"^\s+await\b")
SPREAD_DECLARATION = re.compile(r"^(?:(?:@\w+(?:\([^)]*\))?|static)\s+)*(const|var|enum)\b")
TOP_ANNOTATION = re.compile(r"^@\w+(\(.*\))?\s*$")
EMIT = re.compile(r"^\s+[\w.\[\]]*\.emit\(")
ASSERT = re.compile(r"^\s+assert\w*\(")
CONTINUATION = re.compile(r"^\s+(elif\b|else\s*:)")
FUNCTION = re.compile(r"^\s*(static\s+)?func\s")
GROUP = re.compile(r"^@export_(group|subgroup|category)\b")
CLASS_HEADER = re.compile(r"^\s*(extends|class_name)\b")
REGION = re.compile(r"^#(end)?region\b")
CLASS_ANNOTATION = re.compile(r"^\s*@(tool|icon|abstract|static_unload)\b")
MEMBER = re.compile(
    r"^\s*(signal|enum|const|var|func|class|static|@export\w*|@rpc\w*|@warning_ignore\w*|@onready)\b"
)
TREE_ENTRY = re.compile(r"^\s+(?:[\w.\[\]()]*\.)?(add_child|add_sibling|reparent)\(")
VAR_LINE = re.compile(r"^\s+var\s")
ANNOTATION = re.compile(r"^\s+@\w+(\(.*\))?\s*$")
CONTINUED = (",", "(", "[", "{", "\\")
VAR_DECLARATION = re.compile(r"^(\t+)var\s+(\w+)")
FIRST_NAME = re.compile(r"^\t*(\w+)")
STEP_EXEMPT = re.compile(r"^\s+(#|elif\b|else\s*:|if\b|for\b|while\b|match\b|return\b|await\b)")
STRINGS = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')


def indent_of(line):
    return len(re.match(r"\t*", line).group())


def bracket_delta(line):
    code = STRINGS.sub("", line).split("#", 1)[0]
    delta = 0

    for character in code:
        if character in "([{":
            delta += 1
        elif character in ")]}":
            delta -= 1

    return delta


def continues_awaits(line, previous):
    if not AWAIT.match(line) or not AWAIT.match(previous):
        return False

    return indent_of(previous) == indent_of(line)


def needs_blank(line, previous, head=None):
    if previous is None or previous.rstrip().endswith(":"):
        return False

    if CONTINUATION.match(line):
        return False

    if ASSERT.match(line):
        return not ASSERT.match(head or previous)

    if EMIT.match(line):
        return not EMIT.match(previous)

    if EMIT.match(previous):
        return True

    if ASSERT.match(head or previous):
        return True

    if TREE_ENTRY.match(line):
        return not TREE_ENTRY.match(head or previous)

    if TREE_ENTRY.match(head or previous):
        return True

    if continues_awaits(line, head or previous):
        return False

    if SPACED.match(line):
        return True

    return indent_of(previous) > indent_of(line)


def declares(lines, index):
    if VAR_LINE.match(lines[index]):
        return True

    if not ANNOTATION.match(lines[index]) or index + 1 >= len(lines):
        return False

    return bool(VAR_LINE.match(lines[index + 1]) or ANNOTATION.match(lines[index + 1]))


def needs_blank_above_var(line_declares, previous, head_declares, line):
    if previous is None or not line_declares or head_declares:
        return False

    code = STRINGS.sub("", previous).split("#", 1)[0].strip()

    if not code or code.endswith(CONTINUED):
        return False

    return indent_of(previous) == indent_of(line) and not opens_block(previous)


def needs_blank_above_doc(line, previous):
    if not line.startswith("##") or previous is None:
        return False

    previous = previous.strip()

    if not previous or previous.startswith("#"):
        return False

    return not GROUP.match(previous)


def comments_a_member(lines, index):
    line = lines[index]

    if not line.startswith("#") or line.startswith("##") or REGION.match(line) or index == 0:
        return False

    previous = lines[index - 1].strip()

    if not previous or previous.startswith("#") or GROUP.match(previous):
        return False

    while index < len(lines) and lines[index].startswith("#"):
        index += 1

    return index < len(lines) and bool(MEMBER.match(lines[index]) and lines[index][0] != "\t")


def opens_block(line):
    return STRINGS.sub("", line).split("#", 1)[0].rstrip().endswith(":")


def needs_blank_above_comment(line, previous):
    if previous is None or opens_block(previous):
        return False

    return indent_of(previous) >= indent_of(line)


def run_length(lines, depths, start, indent):
    count = 0

    for index in range(start, len(lines)):
        line = lines[index]

        if not line.strip() or indent_of(line) < indent:
            break

        starts_statement = depths[index] == 0 and not line.strip().startswith("#")

        if indent_of(line) == indent and starts_statement:
            count += 1

    return count

