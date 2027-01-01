import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from gd_spacing_rules.gdscript_inserts import find_inserts


def inserts_in_body(*body):
    return find_inserts(["func _ready() -> void:", *[f"\t{line}" for line in body]])


class GroupsAwaits(unittest.TestCase):
    def test_check_allows_consecutive_awaits_when_indent_matches(self):
        self.assertEqual(inserts_in_body("await click(first)", "await click(second)"), [])

    def test_check_flags_await_when_it_follows_other_statement(self):
        self.assertEqual(inserts_in_body("step()", "await click(first)"), [2])

    def test_check_flags_await_when_it_follows_nested_await(self):
        found = inserts_in_body("if ready:", "\tawait click(first)", "await click(second)")

        self.assertEqual(found, [3])


if __name__ == "__main__":
    unittest.main()
