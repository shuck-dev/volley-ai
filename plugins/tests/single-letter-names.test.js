import { describe, it } from "node:test"
import assert from "node:assert/strict"
import { readFileSync, readdirSync } from "node:fs"
import { join, dirname } from "node:path"
import { fileURLToPath } from "node:url"
import { findSingleLetterNames } from "../../scripts/lint/single-letter-names.js"

const here = dirname(fileURLToPath(import.meta.url))

describe("single-letter-names lint", () => {
  const flagged = [
    ["const", "const t = 1"],
    ["let", "let i = 0"],
    ["var", "var c = 1"],
    ["for loop index", "for (let i = 0; i < 3; i++) {}"],
    ["for-of binding", "for (const m of minions) {}"],
    ["arrow parenthesised", "items.map((m) => m.id)"],
    ["arrow second param", "items.map((minion, i) => minion)"],
    ["arrow bare", "items.map(m => m.id)"],
    ["async arrow", "async (p) => { await p }"],
    ["catch binding", "try {} catch (e) {}"],
    ["function param", "function pick(s) { return s }"],
  ]

  for (const [label, source] of flagged) {
    it(`flags ${label}`, () => assert.equal(findSingleLetterNames(source).length > 0, true))
  }

  const allowed = [
    ["full words", "const minion = 1\nfor (let index = 0; index < 3; index++) {}\nitems.map((item) => item)"],
    ["letter inside a string", 'const label = "a (m) => m and let i = 1"'],
    ["comment line", "// const t = 1"],
    ["call parens", "launch(minion, index)"],
    ["underscore placeholder", "items.map((_, index) => index)"],
  ]

  for (const [label, source] of allowed) {
    it(`allows ${label}`, () => assert.deepEqual(findSingleLetterNames(source), []))
  }

  it("reports the line and name", () => {
    assert.deepEqual(findSingleLetterNames("const ok = 1\nconst t = 2"), [{ line: 2, name: "t" }])
  })

  it("finds none in the repo's plugins", () => {
    const pluginsDir = join(here, "..")
    const files = [pluginsDir, here].flatMap((dir) =>
      readdirSync(dir).filter((name) => name.endsWith(".js")).map((name) => join(dir, name)),
    )
    const findings = files.flatMap((file) =>
      findSingleLetterNames(readFileSync(file, "utf8")).map((finding) => `${file}:${finding.line} ${finding.name}`),
    )
    assert.deepEqual(findings, [])
  })
})
