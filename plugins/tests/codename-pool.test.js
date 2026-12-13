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

describe("codename uniqueness per session", () => {

  it("assigns a unique codename each time until the pool is exhausted", () => {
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

  it("returns null when pool is empty", () => {
    const used = new Set(POOL)
    const name = pickCodenameSessionUnique(used)
    assert.equal(name, null)
  })

  it("does NOT reassign a codename after its minion finishes", () => {
    const used = new Set()

    const first = pickCodenameSessionUnique(used)
    assert.ok(first !== null)

    // markDone leaves usedNames untouched: names are session-scoped.
    const second = pickCodenameSessionUnique(used)

    assert.notEqual(second, first, "a finished minion's codename was reassigned in the same session")
    assert.ok(used.has(first))
  })

  it("names stay used even after minion completes", () => {
    const used = new Set()
    const dipper = pickCodenameSessionUnique(used)
    assert.equal(dipper, "Dipper")

    const next = pickCodenameSessionUnique(used)
    assert.notEqual(next, "Dipper", "Dipper should still be in use after minion completed")
    assert.ok(next !== null)
  })
})

describe("pool integrity", () => {

  it("every name in codenames.json resolves to a unique entry", () => {
    const seen = new Set()

    for (const name of POOL) {
      assert.ok(!seen.has(name), `duplicate codename "${name}" found across universes`)
      seen.add(name)
    }
  })

  it("pool is non-empty", () => {
    assert.ok(POOL.length > 0, "codename pool must not be empty")
  })

  it("Gru is NOT in the pool", () => {
    assert.ok(!POOL.includes("Gru"), "Gru is reserved for the dispatcher")
  })

  it("agent pool contains only named individuals", () => {
    const forbidden = ["Slig", "Minion", "Hearthian", "Nomai", "Mudokon", "Glukkon", "Vykkers"]

    for (const name of POOL) {
      for (const bad of forbidden) {
        assert.ok(name !== bad, `"${bad}" is a group label, not a named individual`)
      }
    }
  })
})
