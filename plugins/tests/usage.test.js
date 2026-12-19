import assert from "node:assert/strict"
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { after, beforeEach, describe, it } from "node:test"

const root = mkdtempSync(join(tmpdir(), "usage-plugin-"))
const gold = join(root, "gold")
const work = join(root, "work")
const log = join(root, "usage", "usage.jsonl")

process.env.VOLLEY_USAGE_LOG = log
process.env.VOLLEY_USAGE_GOLDEN = gold
process.env.VOLLEY_USAGE_WORKING = work

function write(path, content) {
  mkdirSync(dirname(path), { recursive: true })
  writeFileSync(path, content)
}

write(join(gold, "trunk_a", "feedback_named.md"), "---\nname: feedback_named\nmetadata:\n  node_type: memory\n---\nbody\n")
write(join(work, "trunk_a", "feedback_named.md"), "---\nname: feedback_named\nmetadata:\n  node_type: memory\n---\nbody\n")
write(join(gold, "trunk_a", "project_unnamed.md"), "---\nmetadata:\n  node_type: memory\n---\nbody\n")
write(join(work, "trunk_a", "feedback_other.md"), "---\nname: feedback_other\nmetadata:\n  node_type: memory\n---\nbody\n")
write(join(gold, "skills", "demo", "SKILL.md"), "---\nname: demo\n---\nskill body\n")
write(join(gold, "usage", "note.md"), "---\nname: usage_note\n---\nbody\n")
write(join(gold, "scratchpads", "note.md"), "---\nname: scratch_note\n---\nbody\n")
write(join(gold, ".git", "note.md"), "---\nname: git_note\n---\nbody\n")
write(join(gold, "trunk_a", "note.sh"), "echo hi\n")
write(join(root, "outside.md"), "---\nname: outside\n---\nbody\n")

const { default: plugin } = await import("../usage.js")

const handlers = {}
const sessionParents = new Map()
const failingSessions = new Set()
const failingOnceSessions = new Set()
const context = {
  directory: gold,
  tool: { hook: async (name, fn) => { handlers[name] = fn } },
  session: {
    get: async ({ sessionID }) => {
      if (failingSessions.has(sessionID)) throw new Error("session lookup failed")
      if (failingOnceSessions.has(sessionID)) {
        failingOnceSessions.delete(sessionID)
        throw new Error("transient session lookup failure")
      }

      return { id: sessionID, parentID: sessionParents.get(sessionID) }
    },
  },
}
await plugin.setup(context)

async function complete(event) {
  await handlers["execute.after"]({ status: "completed", sessionID: "ses_read", tool: "read", ...event })
}

function logLines() {
  if (!existsSync(log)) return []

  return readFileSync(log, "utf8")
    .trim()
    .split("\n")
    .filter(Boolean)
    .map((line) => JSON.parse(line))
}

describe("usage plugin", () => {
  beforeEach(() => rmSync(log, { force: true }))
  after(() => rmSync(root, { recursive: true, force: true }))

  it("logs a read of a golden bank node", async () => {
    await complete({ input: { path: join(gold, "trunk_a", "feedback_named.md") } })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].kind, "read")
    assert.equal(lines[0].node, "feedback_named")
    assert.equal(lines[0].path, "trunk_a/feedback_named")
    assert.equal(lines[0].session, "ses_read")
    assert.equal(lines[0].subagent, false)
    assert.equal(lines[0].agent_type, undefined)
    assert.equal(lines[0].agent_id, undefined)
  })

  it("reads the filePath field and resolves a working bank node", async () => {
    await complete({ input: { filePath: join(work, "trunk_a", "feedback_other.md") } })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].node, "feedback_other")
  })

  it("falls back to the bank-relative path without a frontmatter name", async () => {
    await complete({ input: { path: join(gold, "trunk_a", "project_unnamed.md") } })

    assert.equal(logLines()[0].node, "trunk_a/project_unnamed")
  })

  it("logs a skill load", async () => {
    await complete({ tool: "skill", input: { name: "demo" } })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].kind, "skill")
    assert.equal(lines[0].node, "demo")
  })

  it("logs a bash cat of an absolute memory node", async () => {
    await complete({
      tool: "bash",
      input: { command: `cat ${join(gold, "trunk_a", "feedback_named.md")}` },
    })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].kind, "read")
    assert.equal(lines[0].node, "feedback_named")
  })

  it("logs a bash relative cat through cd and the session directory", async () => {
    await complete({
      tool: "bash",
      input: { command: `cd ${join(gold, "trunk_a")} && cat feedback_named.md` },
    })

    context.directory = join(work, "trunk_a")
    await complete({ tool: "bash", sessionID: "ses_bash", input: { command: "cat feedback_other.md" } })
    context.directory = gold

    const lines = logLines()
    assert.equal(lines.length, 2)
    assert.equal(lines[0].node, "feedback_named")
    assert.equal(lines[1].node, "feedback_other")
  })

  it("records child session fields for a subagent", async () => {
    sessionParents.set("ses_child", "ses_parent")
    await complete({
      tool: "skill",
      sessionID: "ses_child",
      agent: "memory-keeper",
      input: { id: "demo" },
    })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].session, "ses_parent")
    assert.equal(lines[0].subagent, true)
    assert.equal(lines[0].agent_type, "memory-keeper")
    assert.equal(lines[0].agent_id, "ses_child")
  })

  it("walks a multi-hop child session chain to the root", async () => {
    sessionParents.set("ses_grandchild", "ses_mid")
    sessionParents.set("ses_mid", "ses_root")
    await complete({
      tool: "skill",
      sessionID: "ses_grandchild",
      agent: "memory-keeper",
      input: { name: "demo" },
    })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].session, "ses_root")
    assert.equal(lines[0].subagent, true)
    assert.equal(lines[0].agent_type, "memory-keeper")
    assert.equal(lines[0].agent_id, "ses_grandchild")
  })

  it("keeps the known parent when a later session lookup rejects", async () => {
    sessionParents.set("ses_child_fail", "ses_parent_known")
    failingSessions.add("ses_parent_known")
    await complete({
      tool: "skill",
      sessionID: "ses_child_fail",
      agent: "memory-keeper",
      input: { name: "demo" },
    })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].session, "ses_parent_known")
    assert.equal(lines[0].subagent, true)
    assert.equal(lines[0].agent_id, "ses_child_fail")
  })

  it("retries a failed lookup instead of caching the partial identity", async () => {
    sessionParents.set("ses_retry_child", "ses_retry_parent")
    sessionParents.set("ses_retry_parent", "ses_retry_root")
    failingOnceSessions.add("ses_retry_parent")
    await complete({
      tool: "skill",
      sessionID: "ses_retry_child",
      agent: "memory-keeper",
      input: { name: "demo" },
    })

    const first = logLines()[0]
    assert.equal(first.session, "ses_retry_parent")
    assert.equal(first.subagent, true)
    assert.equal(first.agent_id, "ses_retry_child")
    rmSync(log, { force: true })

    await complete({
      tool: "skill",
      sessionID: "ses_retry_child",
      agent: "memory-keeper",
      input: { name: "demo" },
    })

    const second = logLines()[0]
    assert.equal(second.session, "ses_retry_root")
    assert.equal(second.subagent, true)
    assert.equal(second.agent_id, "ses_retry_child")
  })

  it("stops on a session parent cycle", async () => {
    sessionParents.set("ses_cycle_a", "ses_cycle_b")
    sessionParents.set("ses_cycle_b", "ses_cycle_a")
    await complete({
      tool: "skill",
      sessionID: "ses_cycle_a",
      agent: "looper",
      input: { name: "demo" },
    })

    const lines = logLines()
    assert.equal(lines.length, 1)
    assert.equal(lines[0].subagent, true)
    assert.equal(lines[0].agent_id, "ses_cycle_a")
  })

  it("leaves agent fields off a main-session tool call", async () => {
    await complete({ agent: "build", input: { path: join(gold, "trunk_a", "feedback_named.md") } })

    const lines = logLines()
    assert.equal(lines[0].subagent, false)
    assert.equal(lines[0].agent_type, undefined)
    assert.equal(lines[0].agent_id, undefined)
  })

  it("ignores skipped paths, non-md files, other tools and failed calls", async () => {
    await complete({ input: { path: join(root, "outside.md") } })
    await complete({ input: { path: join(gold, "trunk_a", "note.sh") } })
    await complete({ input: { path: join(gold, "usage", "note.md") } })
    await complete({ input: { path: join(gold, "scratchpads", "note.md") } })
    await complete({ input: { path: join(gold, ".git", "note.md") } })
    await complete({ tool: "bash", input: { command: "ls" } })
    await complete({ tool: "bash", input: { command: `grep body ${join(gold, "trunk_a", "feedback_named.md")}` } })
    await complete({ tool: "skill", input: {} })
    await complete({ tool: "read", status: "error", input: { path: join(gold, "trunk_a", "feedback_named.md") } })

    assert.equal(logLines().length, 0)
  })
})
