import assert from "node:assert/strict"
import { mkdtempSync, rmSync, utimesSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after, describe, it } from "node:test"

const runtime = mkdtempSync(join(tmpdir(), "code-style-gate-"))
process.env.XDG_RUNTIME_DIR = runtime

const { default: plugin } = await import("../code-style-skill-gate.js")

const handlers = {}
await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

let sessionCount = 0

function freshSession() {
  sessionCount += 1

  return `session-${sessionCount}`
}

function run(event) {
  try {
    handlers["execute.before"](event)
  } catch {
    return "deny"
  }

  return "allow"
}

function write(sessionID, path) {
  return { tool: "write", sessionID, input: { path } }
}

function edit(sessionID, path) {
  return { tool: "edit", sessionID, input: { filePath: path } }
}

const GATED = ["scripts/ball.gd", "scenes/court.tscn", "shaders/ball.gdshader", "shaders/common.gdshaderinc"]
const UNGATED = ["BEST_PRACTICES.md", "shaders/ball.gdshaderx", "shaders/ball.gdshader.uid"]

describe("code style gate", () => {
  after(() => rmSync(runtime, { recursive: true, force: true }))

  for (const path of GATED) {
    it(`denies write of ${path} when no skill is loaded`, () => {
      assert.equal(run(write(freshSession(), path)), "deny")
    })

    it(`denies edit of ${path} when no skill is loaded`, () => {
      assert.equal(run(edit(freshSession(), path)), "deny")
    })

    it(`allows write of ${path} when skill is loaded`, () => {
      const session = freshSession()
      run({ tool: "skill", sessionID: session, input: { name: "code-style" } })

      assert.equal(run(write(session, path)), "allow")
    })
  }

  for (const path of UNGATED) {
    it(`allows write of ${path} when no skill is loaded`, () => {
      assert.equal(run(write(freshSession(), path)), "allow")
    })
  }

  it("denies write when only another skill is loaded", () => {
    const session = freshSession()
    run({ tool: "skill", sessionID: session, input: { name: "commits" } })

    assert.equal(run(write(session, "scripts/ball.gd")), "deny")
  })

  it("allows write when skill file is read", () => {
    const session = freshSession()
    run({ tool: "read", sessionID: session, input: { path: "/repo/skills/code-style/SKILL.md" } })

    assert.equal(run(write(session, "shaders/ball.gdshader")), "allow")
  })

  it("denies write when another file is read", () => {
    const session = freshSession()
    run({ tool: "read", sessionID: session, input: { path: "/repo/CODE_STYLE.md" } })

    assert.equal(run(write(session, "scripts/ball.gd")), "deny")
  })

  it("denies write when only another session loaded skill", () => {
    run({ tool: "skill", sessionID: freshSession(), input: { name: "code-style" } })

    assert.equal(run(write(freshSession(), "scripts/ball.gd")), "deny")
  })

  it("denies write when skill stamp is 90 minutes old", () => {
    const session = freshSession()
    run({ tool: "skill", sessionID: session, input: { name: "code-style" } })
    const old = new Date(Date.now() - 90 * 60 * 1000)
    utimesSync(join(runtime, "volley-code-style-skill", `${session}.stamp`), old, old)

    assert.equal(run(write(session, "scripts/ball.gd")), "deny")
  })
})
