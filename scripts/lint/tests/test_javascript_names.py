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
    def test_check_flags_single_letter_name_in_each_declaration_form(self):
        cases = {
            "check flags name declared by const": "const t = 1",
            "check flags name declared by let": "let i = 0",
            "check flags name declared by var": "var c = 1",
            "check flags name declared by for loop index": "for (let i = 0; i < 3; i++) {}",
            "check flags name declared by for of binding": "for (const m of minions) {}",
            "check flags name declared by parenthesised arrow parameter": "items.map((m) => m.id)",
            "check flags name declared by second arrow parameter": "items.map((minion, i) => minion)",
            "check flags name declared by bare arrow parameter": "items.map(m => m.id)",
            "check flags name declared by async arrow parameter": "async (p) => { await p }",
            "check flags name declared by catch binding": "try {} catch (e) {}",
            "check flags name declared by function parameter": "function pick(s) { return s }",
            "check flags name declared by method parameter": "class Box {\n  put(s) {}\n}",
            "check flags name declared by destructuring": "const { a, b: c } = pair",
        }

        for label, source in cases.items():
            with self.subTest(label):
                self.assertNotEqual(single_letters(source), [])

    def test_check_flags_every_declarator_when_one_statement_holds_two(self):
        self.assertEqual(single_letters("const a = 1, b = 2"), ["a", "b"])

    def test_check_flags_parameter_when_it_sits_on_own_line(self):
        self.assertEqual(declared("function pick(\n  first,\n  s,\n) {}\n"), [(1, "pick"), (2, "first"), (3, "s")])

    def test_check_reports_line_and_name(self):
        self.assertEqual(declared("const ok = 1\nconst t = 2"), [(1, "ok"), (2, "t")])


class AllowsCode(unittest.TestCase):
    def test_check_allows_each_form_that_declares_no_single_letter_name(self):
        cases = {
            "check allows code when names are full words": "const minion = 1\nfor (let index = 0; index < 3; index++) {}\nitems.map((item) => item)",
            "check allows code when letter is inside string": 'const label = "a (m) => m and let i = 1"',
            "check allows code when letter is in comment line": "// const t = 1",
            "check allows code when letter is in block comment": "/* const t = 1 */",
            "check allows code when parentheses belong to call": "launch(minion, index)",
            "check allows code when parentheses belong to condition": "if (count) {\n}",
            "check allows code when name is underscore placeholder": "items.map((_, index) => index)",
            "check allows code when letter is in template body": "const text = `\n  const t = 1\n`",
            "check allows code when words start like keyword": "const variable = 1\nconst constant = 2",
        }

        for label, source in cases.items():
            with self.subTest(label):
                self.assertEqual(single_letters(source), [])

    def test_check_reads_past_regex_literal_when_it_holds_double_slashes(self):
        self.assertEqual(single_letters("const pattern = /https?:\\/\\//; const t = 1"), ["t"])

    def test_check_reads_code_when_it_follows_block_comment(self):
        self.assertEqual(single_letters("/* note */ const t = 1"), ["t"])

    def test_check_lists_abbreviation_as_declared_name(self):
        self.assertEqual(declared("const btn = 1"), [(1, "btn")])


class ChecksTheRepoPlugins(unittest.TestCase):
    def test_check_finds_no_single_letter_name_in_plugins(self):
        plugins = Path(__file__).resolve().parents[3] / "plugins"
        findings = []

        for path in sorted(plugins.glob("*.js")) + sorted((plugins / "tests").glob("*.js")):
            findings += [f"{path}:{line} {name}" for line, name in check_full_words.javascript_names(str(path)) if len(name) == 1 and name != check_full_words.UNUSED_NAME]

        self.assertEqual(findings, [])


if __name__ == "__main__":
    unittest.main()
