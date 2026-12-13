import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_full_words


def declared(source):
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "sample.js"
        path.write_text(source)

        return list(check_full_words.javascript_names(str(path)))


def single_letters(source):
    return [name for _, name in declared(source) if len(name) == 1 and name != check_full_words.UNUSED_NAME]


class FlagsSingleLetterNames(unittest.TestCase):
    def test_flags_each_declaration_form(self):
        cases = {
            "const": "const t = 1",
            "let": "let i = 0",
            "var": "var c = 1",
            "for loop index": "for (let i = 0; i < 3; i++) {}",
            "for of binding": "for (const m of minions) {}",
            "arrow parenthesised": "items.map((m) => m.id)",
            "arrow second parameter": "items.map((minion, i) => minion)",
            "arrow bare": "items.map(m => m.id)",
            "async arrow": "async (p) => { await p }",
            "catch binding": "try {} catch (e) {}",
            "function parameter": "function pick(s) { return s }",
            "method parameter": "class Box {\n  put(s) {}\n}",
            "destructured": "const { a, b: c } = pair",
        }

        for label, source in cases.items():
            with self.subTest(label):
                self.assertNotEqual(single_letters(source), [])

    def test_flags_every_declarator_in_one_statement(self):
        self.assertEqual(single_letters("const a = 1, b = 2"), ["a", "b"])

    def test_flags_a_parameter_on_its_own_line(self):
        self.assertEqual(declared("function pick(\n  first,\n  s,\n) {}\n"), [(1, "pick"), (2, "first"), (3, "s")])

    def test_reports_the_line_and_name(self):
        self.assertEqual(declared("const ok = 1\nconst t = 2"), [(1, "ok"), (2, "t")])


class AllowsCode(unittest.TestCase):
    def test_allows_each_form(self):
        cases = {
            "full words": "const minion = 1\nfor (let index = 0; index < 3; index++) {}\nitems.map((item) => item)",
            "letter inside a string": 'const label = "a (m) => m and let i = 1"',
            "comment line": "// const t = 1",
            "block comment": "/* const t = 1 */",
            "call parentheses": "launch(minion, index)",
            "condition parentheses": "if (count) {\n}",
            "underscore placeholder": "items.map((_, index) => index)",
            "template body": "const text = `\n  const t = 1\n`",
            "words that start like a keyword": "const variable = 1\nconst constant = 2",
        }

        for label, source in cases.items():
            with self.subTest(label):
                self.assertEqual(single_letters(source), [])

    def test_reads_past_a_regex_literal_holding_double_slashes(self):
        self.assertEqual(single_letters("const pattern = /https?:\\/\\//; const t = 1"), ["t"])

    def test_reads_code_after_a_block_comment(self):
        self.assertEqual(single_letters("/* note */ const t = 1"), ["t"])

    def test_still_flags_abbreviations(self):
        self.assertEqual(declared("const btn = 1"), [(1, "btn")])


class ChecksTheRepoPlugins(unittest.TestCase):
    def test_finds_no_single_letter_name_in_the_plugins(self):
        plugins = Path(__file__).resolve().parents[3] / "plugins"
        findings = []

        for path in sorted(plugins.glob("*.js")) + sorted((plugins / "tests").glob("*.js")):
            findings += [f"{path}:{line} {name}" for line, name in check_full_words.javascript_names(str(path)) if len(name) == 1 and name != check_full_words.UNUSED_NAME]

        self.assertEqual(findings, [])


if __name__ == "__main__":
    unittest.main()
