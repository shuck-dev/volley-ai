"""Finds the lines in GDScript that need a blank line above them."""


from gd_spacing_rules.gdscript_lines import (
    ANNOTATION,
    CLASS_ANNOTATION,
    CLASS_HEADER,
    CONTINUATION,
    FIRST_NAME,
    FUNCTION,
    MEMBER,
    SPREAD_DECLARATION,
    STEP_EXEMPT,
    TOP_ANNOTATION,
    TREE_ENTRY,
    VAR_DECLARATION,
    bracket_delta,
    comments_a_member,
    declares,
    indent_of,
    needs_blank,
    needs_blank_above_comment,
    needs_blank_above_doc,
    needs_blank_above_var,
    run_length,
)


def acts_on(line, names, indent):
    first = FIRST_NAME.match(line)

    return indent_of(line) == indent and first is not None and first.group(1) in names


def find_build_use_inserts(lines):
    inserts = set()
    depths = []
    depth = 0

    for line in lines:
        depths.append(depth)
        depth += bracket_delta(line)

    index = 0

    while index < len(lines):
        opening = VAR_DECLARATION.match(lines[index])

        if not opening or depths[index] > 0:
            index += 1
            continue

        indent = len(opening.group(1))
        names = set()
        step_lines = 0
        previous_was_var = True
        end = index

        while end < len(lines):
            line = lines[end]
            declaration = VAR_DECLARATION.match(line)

            if depths[end] > 0 or indent_of(line) > indent:
                end += 1
                continue

            if TREE_ENTRY.match(line) and indent_of(line) == indent:
                break

            if ANNOTATION.match(line) and indent_of(line) == indent and declares(lines, end):
                step_lines += 1
                end += 1
                continue

            if declaration and indent_of(line) == indent:
                if not previous_was_var and step_lines:
                    break

                names.add(declaration.group(2))
            elif not acts_on(line, names, indent):
                break

            previous_was_var = bool(declaration)
            step_lines += 1
            end += 1

        index = max(end, index + 1)

        if end >= len(lines) or step_lines < 2:
            continue

        following = lines[end]

        if indent_of(following) != indent or STEP_EXEMPT.match(following) or not following.strip():
            continue

        if run_length(lines, depths, end, indent) >= 2:
            inserts.add(end)

    return inserts


def find_file_doc_wedges(lines):
    index = 0

    while index < len(lines):
        if lines[index].strip() == "":
            index += 1
            continue

        if CLASS_HEADER.match(lines[index]) or CLASS_ANNOTATION.match(lines[index]):
            index += 1
            continue

        break

    if index >= len(lines) or not lines[index].startswith("##"):
        return []

    while index < len(lines) and lines[index].startswith("##"):
        index += 1

    if index >= len(lines) or lines[index].strip() == "":
        return []

    if MEMBER.match(lines[index]):
        return []

    return [index]


def bunches(line):
    return bool(line.strip()) and not line.startswith("#")


def find_spread_declaration_inserts(lines):
    """Return indexes needing a blank line around a top-level declaration whose value runs over several lines."""
    inserts = []
    index = 0

    while index < len(lines):
        line = lines[index]

        if not line.strip() or indent_of(line) > 0 or not SPREAD_DECLARATION.match(line):
            index += 1
            continue

        depth = bracket_delta(line)

        if depth <= 0:
            index += 1
            continue

        end = index

        while depth > 0 and end + 1 < len(lines):
            end += 1
            depth += bracket_delta(lines[end])

        start = index

        while start > 0 and TOP_ANNOTATION.match(lines[start - 1]):
            start -= 1

        if start > 0 and bunches(lines[start - 1]):
            inserts.append(start)

        if end + 1 < len(lines) and bunches(lines[end + 1]):
            inserts.append(end + 1)

        index = end + 1

    return inserts


def find_inserts(lines):
    inserts = set()
    depth = 0
    previous_code = None
    statement_head = None
    head_declares = False
    comment_start = None
    comment_pending = False

    for index, line in enumerate(lines):
        stripped = line.strip()
        inside_expression = depth > 0
        depth += bracket_delta(line)

        if not stripped:
            if comment_pending:
                inserts.add(comment_start)

            previous_code = None
            statement_head = None
            comment_start = None
            comment_pending = False
            continue

        if indent_of(line) == 0 and (
            needs_blank_above_doc(line, lines[index - 1] if index else None)
            or comments_a_member(lines, index)
        ):
            inserts.add(index)

        if indent_of(line) == 0 or FUNCTION.match(line):
            if comment_pending:
                inserts.add(comment_start)

            previous_code = None
            statement_head = None
            comment_start = None
            comment_pending = False
            continue

        if inside_expression:
            if depth == 0:
                previous_code = line

            continue

        if stripped.startswith("#"):
            if comment_start is None:
                comment_start = index
                comment_pending = needs_blank_above_comment(line, previous_code)

            continue

        anchor = index if comment_start is None else comment_start

        if CONTINUATION.match(line):
            comment_pending = False

        line_declares = declares(lines, index)
        opens_step = comment_start is None and needs_blank_above_var(
            line_declares, previous_code, head_declares, line
        )

        if comment_pending or opens_step or needs_blank(line, previous_code, statement_head):
            inserts.add(anchor)

        previous_code = line
        statement_head = line
        head_declares = line_declares
        comment_start = None
        comment_pending = False

    if comment_pending:
        inserts.add(comment_start)

    return sorted(inserts)
