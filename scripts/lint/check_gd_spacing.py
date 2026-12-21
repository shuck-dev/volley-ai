#!/usr/bin/env python3
"""Check or fix the blank-line rules in GDScript function bodies, above documented and commented members, around assert blocks, after var-built steps, around tree entry, around top-level declarations whose value spans several lines, and after the file doc.
Shell and Python files get the shorter rule: a blank line above a control keyword that follows another statement in its block.
"""


import sys

from gd_spacing_rules.gdscript_inserts import (
    find_build_use_inserts,
    find_file_doc_wedges,
    find_inserts,
    find_spread_declaration_inserts,
)
from gd_spacing_rules.script_inserts import find_script_inserts


def main(arguments):
    fix = "--fix" in arguments
    paths = [argument for argument in arguments if argument != "--fix"]
    failed = False

    for path in paths:
        with open(path) as handle:
            lines = handle.read().split("\n")

        if path.endswith((".sh", ".py")):
            inserts = find_script_inserts(lines, path.endswith(".py"))
        else:
            inserts = sorted(
                set(
                    find_inserts(lines)
                    + find_file_doc_wedges(lines)
                    + find_spread_declaration_inserts(lines)
                )
                | find_build_use_inserts(lines)
            )

        if not inserts:
            continue

        if fix:
            for index in reversed(inserts):
                lines.insert(index, "")

            with open(path, "w") as handle:
                handle.write("\n".join(lines))

            continue

        failed = True

        for index in inserts:
            print(f"{path}:{index + 1}: add a blank line above: {lines[index].strip()}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
