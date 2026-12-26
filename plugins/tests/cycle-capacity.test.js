import assert from "node:assert/strict"
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { after, describe, it } from "node:test"
import { fileURLToPath } from "node:url"

import plugin, { createPlugin, payloadFor } from "../cycle-capacity.js"
import { runHookScript } from "../lib/run-script.js"

const REAL_SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "hooks", "cycle-capacity.py")
const work = mkdtempSync(join(tmpdir(), "cycle-capacity-plugin-"))

// A stand-in hook that records the payload it was sent and prints the answer in ANSWER_FILE.
const STUB = `import os, sys
open(os.environ["PAYLOAD_FILE"], "w").write(sys.stdin.read())
sys.stdout.write(open(os.environ["ANSWER_FILE"]).read())
`
const stubScript = join(work, "stub.py")
const payloadFile = join(work, "payload.json")
const answerFile = join(work, "answer.json")

writeFileSync(stubScript, STUB)
process.env.PAYLOAD_FILE = payloadFile
process.env.ANSWER_FILE = answerFile

const DENY = { hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: "Cycle 20 is full" } }
const TOTALS = { hookSpecificOutput: { hookEventName: "PostToolUse", additionalContext: "cycle-capacity: running totals\nCycle 20: 3 of 18" } }

async function handlersFor(script) {
  const handlers = {}

  await createPlugin(script).setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  return handlers
}

function run(script, timeoutMs = 60000, input = {}) {
  return runHookScript({ interpreter: "python3", script, input, timeoutMs })
}

function answer(value) {
  writeFileSync(answerFile, typeof value === "string" ? value : JSON.stringify(value))
}

describe("cycle capacity plugin", () => {
  const nameFor = (tool) => payloadFor("PreToolUse", { tool, input: {} })?.tool_name ?? null
  const maps = (tool, expected) => it(`maps ${tool} to ${expected}`, () => assert.equal(nameFor(tool), expected))
  const ignored = (tool) => it(`ignores ${tool}`, () => assert.equal(nameFor(tool), null))

  maps("linear_save_issue", "mcp__linear__save_issue")
  maps("linear_CreateIssue", "mcp__linear__CreateIssue")
  maps("linear_UpdateIssue", "mcp__linear__UpdateIssue")
  maps("linear_BulkUpdateIssue", "mcp__linear__BulkUpdateIssue")

  ignored("linear_createissue")
  ignored("linear_save_comment")
  ignored("linear_ListIssues")
  ignored("mcp__linear__save_issue")
  ignored("other_save_issue")
  ignored("bash")
  ignored("constructor")
  ignored("toString")
})

describe("cycle capacity plugin", async () => {
  const handlers = await handlersFor(stubScript)
  const before = (tool, input = { title: "x", cycle: 20 }) => handlers["execute.before"]({ tool, input })

  it("throws deny reason when hook denies save", async () => {
    answer(DENY)
    await assert.rejects(before("linear_save_issue"), /Cycle 20 is full/)
  })

  it("sends hook Claude Code payload shape when save runs", async () => {
    answer(DENY)
    await assert.rejects(before("linear_UpdateIssue", { id: "SH-1", cycle: 20 }))
    assert.deepEqual(JSON.parse(readFileSync(payloadFile, "utf8")), {
      hook_event_name: "PreToolUse",
      tool_name: "mcp__linear__UpdateIssue",
      tool_input: { id: "SH-1", cycle: 20 },
    })
  })

  it("throws deny reason when hook denies bulk update", async () => {
    answer(DENY)
    await assert.rejects(before("linear_BulkUpdateIssue", { issues: [] }), /Cycle 20 is full/)
  })

  it("allows save when hook answers empty object", async () => {
    answer({})
    assert.equal(await before("linear_save_issue"), undefined)
  })

  it("allows save when hook answers unknown decision", async () => {
    answer({ hookSpecificOutput: { permissionDecision: "ask", permissionDecisionReason: "hm" } })
    assert.equal(await before("linear_save_issue"), undefined)
  })

  it("skips hook when tool is another one", async () => {
    answer(DENY)
    writeFileSync(payloadFile, "untouched")
    assert.equal(await before("linear_save_comment"), undefined)
    assert.equal(await before("bash", { command: "ls" }), undefined)
    assert.equal(readFileSync(payloadFile, "utf8"), "untouched")
  })

  it("allows save when hook output is unreadable", async () => {
    answer("not json")
    assert.equal(await before("linear_save_issue"), undefined)
  })

  it("allows save when hook prints nothing", async () => {
    answer("")
    assert.equal(await before("linear_save_issue"), undefined)
  })

  it("skips hook when event has no input", async () => {
    answer(DENY)
    writeFileSync(payloadFile, "untouched")
    assert.equal(await handlers["execute.before"]({ tool: "linear_save_issue" }), undefined)
    assert.equal(readFileSync(payloadFile, "utf8"), "untouched")
  })
})

describe("cycle capacity plugin", async () => {
  const handlers = await handlersFor(stubScript)

  async function runAfterHook(tool, status = "completed", content = "saved SH-1\n") {
    const event = { tool, status, input: { title: "x" }, result: { content } }

    await handlers["execute.after"](event)

    return event.result.content
  }

  it("prepends running totals to result when save completes", async () => {
    answer(TOTALS)
    const content = await runAfterHook("linear_save_issue")

    assert.ok(content.startsWith("[cycle-capacity: running totals\nCycle 20: 3 of 18]\n"))
    assert.ok(content.endsWith("saved SH-1\n"))
  })

  it("sends hook PostToolUse payload when save completes", async () => {
    answer(TOTALS)
    await runAfterHook("linear_CreateIssue")
    assert.equal(JSON.parse(readFileSync(payloadFile, "utf8")).hook_event_name, "PostToolUse")
  })

  it("leaves result alone when save fails", async () => {
    answer(TOTALS)
    assert.equal(await runAfterHook("linear_save_issue", "error"), "saved SH-1\n")
  })

  it("leaves result alone when tool is another one", async () => {
    answer(TOTALS)
    assert.equal(await runAfterHook("linear_save_comment"), "saved SH-1\n")
  })

  it("leaves result alone when hook is silent", async () => {
    answer({})
    assert.equal(await runAfterHook("linear_save_issue"), "saved SH-1\n")
  })

  it("leaves result alone when hook output is unreadable", async () => {
    answer("not json")
    assert.equal(await runAfterHook("linear_save_issue"), "saved SH-1\n")
  })
})

describe("cycle capacity plugin", () => {
  it("returns null when script exits non-zero", async () => {
    const crash = join(work, "crash.py")

    writeFileSync(crash, "import sys\nsys.stdout.write('{\"hookSpecificOutput\": {\"permissionDecision\": \"deny\"}}')\nsys.exit(1)\n")
    assert.equal(await run(crash), null)
  })

  it("returns null when script is missing", async () => {
    assert.equal(await run(join(work, "missing.py")), null)
  })

  it("returns null when script outruns timeout", async () => {
    const slow = join(work, "slow.py")

    writeFileSync(slow, "import time\ntime.sleep(30)\n")
    assert.equal(await run(slow, 200), null)
  })

  it("allows save when script crashes", async () => {
    const crash = join(work, "crash2.py")

    writeFileSync(crash, "raise SystemExit(2)\n")
    const handlers = await handlersFor(crash)

    assert.equal(await handlers["execute.before"]({ tool: "linear_save_issue", input: { title: "x" } }), undefined)
  })
})

describe("cycle capacity plugin", () => {
  const payload = (event, tool) => ({ hook_event_name: event, tool_name: tool, tool_input: { title: "x", cycle: 20 } })

  async function withoutKey(callback) {
    const saved = process.env.LINEAR_API_KEY

    delete process.env.LINEAR_API_KEY
    try {
      return await callback()
    } finally {
      if (saved !== undefined) process.env.LINEAR_API_KEY = saved
    }
  }

  it("gets empty object from real hook when tool is not gated", async () => {
    assert.deepEqual(await run(REAL_SCRIPT, 60000, payload("PreToolUse", "mcp__linear__save_comment")), {})
  })

  it("gets empty object from real hook when Linear is unreadable", async () => {
    assert.deepEqual(await withoutKey(() => run(REAL_SCRIPT, 60000, payload("PreToolUse", "mcp__linear__save_issue"))), {})
  })

  it("allows save with real hook when Linear is unreadable", async () => {
    const handlers = {}

    await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })
    const result = await withoutKey(() => handlers["execute.before"]({ tool: "linear_save_issue", input: { title: "x", cycle: 20 } }))

    assert.equal(result, undefined)
  })
})

after(() => rmSync(work, { recursive: true, force: true }))
