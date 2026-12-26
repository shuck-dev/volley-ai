import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { readFileSync } from "node:fs"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const here = dirname(fileURLToPath(import.meta.url))
const codenamesJson = JSON.parse(readFileSync(join(here, "../codenames.json"), "utf8"))
const POOL = Object.values(codenamesJson.pool).flat()

function pickCodenameSessionUnique(usedNames) {
  const free = POOL.find((name) => !usedNames.has(name))

  if (free) { usedNames.add(free); return free }
  return null
}

describe("codename pool", () => {

  it("assigns each name once until pool is exhausted", () => {
    const used = new Set()
    const assigned = new Set()

    for (let index = 0; index < POOL.length; index++) {
      const name = pickCodenameSessionUnique(used)
      assert.ok(name !== null, `pool should have an unused name at iteration ${index}`)
      assert.ok(!assigned.has(name), `codename "${name}" was assigned twice at iteration ${index}`)
      assigned.add(name)
    }
    const overflow = pickCodenameSessionUnique(used)
    assert.equal(overflow, null, "pool exhausted should return null")
  })

  it("returns null when every name is used", () => {
    const used = new Set(POOL)
    const name = pickCodenameSessionUnique(used)
    assert.equal(name, null)
  })

  it("gives another name when first minion finishes", () => {
    const used = new Set()

    const first = pickCodenameSessionUnique(used)
    assert.ok(first !== null)

    // markDone leaves usedNames untouched: names are session-scoped.
    const second = pickCodenameSessionUnique(used)

    assert.notEqual(second, first, "a finished minion's codename was reassigned in the same session")
    assert.ok(used.has(first))
  })

  it("gives Dipper first and another name next", () => {
    const used = new Set()
    const dipper = pickCodenameSessionUnique(used)
    assert.equal(dipper, "Dipper")

    const next = pickCodenameSessionUnique(used)
    assert.notEqual(next, "Dipper", "Dipper should still be in use after minion completed")
    assert.ok(next !== null)
  })
})

describe("codename pool", () => {

  it("holds each name once", () => {
    const seen = new Set()

    for (const name of POOL) {
      assert.ok(!seen.has(name), `duplicate codename "${name}" found across universes`)
      seen.add(name)
    }
  })

  it("holds at least one name", () => {
    assert.ok(POOL.length > 0, "codename pool must not be empty")
  })

  it("omits Gru", () => {
    assert.ok(!POOL.includes("Gru"), "Gru is reserved for the dispatcher")
  })

  it("holds no group label", () => {
    const forbidden = ["Slig", "Minion", "Hearthian", "Nomai", "Mudokon", "Glukkon", "Vykkers"]

    for (const name of POOL) {
      for (const bad of forbidden) {
        assert.ok(name !== bad, `"${bad}" is a group label, not a named individual`)
      }
    }
  })
})
