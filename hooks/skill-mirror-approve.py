#!/usr/bin/env python3
"""Approves a plain cp of skill files from volley-ai into the same skill in the working memory bank.

The bank sits under ~/.claude, so Claude Code prompts for the copy whatever the allow rules say.
Any other command gets no reply, which leaves the prompt in place. It never denies.
"""

import json
import os
import re
import sys

GOLDEN_SKILLS = os.path.expanduser("~/gamedev/volley-ai/skills")
BANK_SKILLS = os.path.expanduser(
    "~/.claude/projects/-home-josh-gamedev-volley/memory/skills"
)
# Quotes, globs, variables, redirects, pipes and newlines all fall outside these characters.
PLAIN_COMMAND = re.compile(r"[A-Za-z0-9_./ -]+")
COPY_FLAGS = {"-r", "-p", "-a"}


def split_copy(command):
    """The sources and destination of a lone plain cp, else None."""

    if not PLAIN_COMMAND.fullmatch(command):
        return None

    words = command.split()

    if words[:1] != ["cp"]:
        return None

    operands = words[1:]

    while operands and operands[0] in COPY_FLAGS:
        operands = operands[1:]

    # Any other flag stays among the operands, where skill_path refuses it as a relative path.
    if len(operands) < 2:
        return None

    return operands[:-1], operands[-1]


def skill_path(path, root):
    """The skill name and the path inside it, or None unless `path` is plainly inside a skill."""
    plain = os.path.normpath(path)

    # A "..", a "." or a symlink on the way would make the written path differ from the real one.
    if path.removesuffix("/") != plain or os.path.realpath(path) != plain:
        return None

    if not plain.startswith(root + "/"):
        return None

    name, _, inside = plain[len(root) + 1 :].partition("/")

    return name, inside


def raise_error(error):
    raise error


def holds_symlink(folder):
    """True when any file or folder below `folder` is a symlink."""

    if not os.path.isdir(folder):
        return False

    for parent, folders, files in os.walk(folder, onerror=raise_error):
        if any(os.path.islink(os.path.join(parent, name)) for name in folders + files):
            return True

    return False


def approves(command):
    """True for a cp that only copies one skill's files onto their mirror."""
    copy = split_copy(command)

    if copy is None:
        return False

    sources, destination = copy
    target = skill_path(destination, BANK_SKILLS)

    if target is None:
        return False

    skill, inside = target
    found = [skill_path(source, GOLDEN_SKILLS) for source in sources]

    if not all(source and source[0] == skill and source[1] for source in found):
        return False

    # Into a missing folder, cp -r spills a source folder's contents instead of nesting it.
    into_mirror_folder = os.path.isdir(destination) and all(
        os.path.dirname(path_inside) == inside for _, path_inside in found
    )
    # cp would nest the source inside a destination that is already a folder.
    onto_same_file = (
        len(found) == 1 and found[0][1] == inside and not os.path.isdir(destination)
    )

    if not (into_mirror_folder or onto_same_file):
        return False

    # cp writes through a symlink in the destination and copies one from the source.
    trees = [*sources, os.path.join(BANK_SKILLS, skill)]

    return not any(holds_symlink(tree) for tree in trees)


def main():
    try:
        payload = json.load(sys.stdin)
        approved = (
            payload["tool_name"] == "Bash"
            # Plan mode should write nothing unasked.
            and payload.get("permission_mode") != "plan"
            and approves(payload["tool_input"]["command"])
        )
    # Any failure leaves the prompt in place.
    except Exception:  # noqa: BLE001
        approved = False

    if not approved:
        return

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PermissionRequest",
                    "decision": {"behavior": "allow"},
                }
            }
        )
    )


if __name__ == "__main__":
    main()
