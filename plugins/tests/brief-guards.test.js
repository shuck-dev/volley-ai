import assert from "node:assert/strict"
import { mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after, describe, it } from "node:test"

import followupCap from "../followup-cap.js"
import quoteGuard from "../josh-quote-guard.js"
import { briefsOf } from "../lib/brief-guard.js"
import { claudeRows } from "../lib/claude-transcript.js"
import { promptAsPlugin } from "../lib/plugin-prompt.js"

// Every fixture is invented. The plugins are off unless this is set, and each reads it at setup.
process.env.VOLLEY_BRIEF_PLUGINS = "1"

const history = mkdtempSync(join(tmpdir(), "quote-guard-plugin-"))
writeFileSync(join(history, "earlier.jsonl"), JSON.stringify({
  type: "user",
  timestamp: "2001-03-02T08:00:00.000Z",
  origin: { kind: "human" },
  message: { content: "the kettle lives on the left shelf" },
}))
process.env.VOLLEY_TRANSCRIPTS_DIR = history
after(() => rmSync(history, { recursive: true, force: true }))

const at = (clock) => Date.parse(`2001-04-07T${clock}Z`)
const josh = (clock, text) => ({ type: "user", id: clock, time: { created: at(clock) }, text })
const gru = (clock, ...content) => ({ type: "assistant", id: clock, time: { created: at(clock) }, content })
const subagent = (id, input, output = "") => ({
  type: "tool",
  id,
  name: "subagent",
  state: { status: "completed", input, content: [{ type: "text", text: output }] },
})

async function guardFor(plugin, messages, parentID) {
  let before
  await plugin.setup({
    tool: { hook: async (_name, fn) => { before = fn } },
    session: { get: async () => ({ parentID }), context: async () => messages },
  })

  return (tool, input) => before({ tool, input, sessionID: "ses_main", id: "current" })
}

const SESSION = [josh("09:02:11", "paint the north fence"), josh("09:07:09", "and the lamp too")]

describe("quote guard", async () => {
  const dispatch = await guardFor(quoteGuard, SESSION)
  const send = (prompt) => dispatch("subagent", { agent: "code-quality", prompt })
  const blocked = (label, prompt, reason) => it(`denies ${label}`, () => assert.rejects(send(prompt), reason))
  const passes = (label, prompt) => it(`allows ${label}`, () => assert.doesNotReject(send(prompt)))

  passes("quote when it is real", 'Josh, 2001-04-07: "and the lamp too"')
  passes("quote when it names PR", 'Josh, 2001-04-07, on PR #12: "paint the north fence"')
  passes("quote when it comes from earlier session", 'Josh, 2001-03-02: "the kettle lives on the left shelf"')
  passes("claim when it has no quote", "Josh approved it.")
  passes("quote when it is inside code", 'Write `Josh, 2001-04-07: "their words"` in the brief.')
  passes("brief when it has no quote", "Review the diff and report each finding.")
  blocked("quote when words are made up", 'Josh, 2001-04-07: "tar the whole roof"', /No message from Josh on 2001-04-07/)
  blocked("quote with offer of message when last word is cut", 'Josh, 2001-04-07: "and the lamp to"', /Josh, 2001-04-07: "and the lamp too"/)
  passes("quote when ellipsis trails", 'Josh, 2001-04-07: "paint the north ..."')
  blocked("quote when made up tail follows dotted inner quote", 'Josh, 2001-04-07: "paint the ".oak" drawer"', /drawer/)
  blocked("quote when piece has two words", 'Josh, 2001-04-07: "paint the ... north fence"', /No message from Josh/)

  it("denies made up quote when swarm minion or resumed session carries it", async () => {
    const made = 'Josh, 2001-04-07: "tar the whole roof"'
    const minions = [{ agent: "verifier", task: "fine" }, { agent: "verifier", task: made }]
    await assert.rejects(dispatch("swarm_dispatch", { minions }), /tar the whole roof/)
    await assert.rejects(dispatch("subagent", { sessionID: "ses_1", prompt: made }), /tar the whole roof/)
  })

  it("allows call when subagent dispatches or tool is shell", async () => {
    const child = await guardFor(quoteGuard, SESSION, "ses_parent")
    await assert.doesNotReject(child("subagent", { agent: "x", prompt: 'Josh, 2001-04-07: "tar the whole roof"' }))
    await assert.doesNotReject(dispatch("shell", { command: "echo Josh" }))
  })

  it("denies quote when words come from plugin prompt", async () => {
    let sent
    await promptAsPlugin({ session: { prompt: async (input) => { sent = input } } }, "ses_main", "the shed is open")
    const message = { ...josh("09:00:00", sent.text), metadata: sent.metadata }
    const guard = await guardFor(quoteGuard, [...SESSION, message])
    await assert.rejects(guard("subagent", { agent: "x", prompt: 'Josh, 2001-04-07: "the shed is open"' }), /shed/)
  })

  it("allows quote when session is unreadable", async () => {
    const guard = await guardFor(quoteGuard, [null])
    await assert.doesNotReject(guard("subagent", { agent: "x", prompt: 'Josh, 2001-04-07: "tar the whole roof"' }))
  })
})

describe("quote guard", async () => {
  const asked = gru("09:08:00", {
    type: "tool",
    id: "q",
    name: "question",
    time: { completed: at("09:32:00") },
    state: {
      status: "completed",
      input: { questions: [{ question: "Which crates?" }] },
      metadata: { answers: [["Only the blue ones"]] },
    },
  })
  const dispatch = await guardFor(quoteGuard, [...SESSION, asked])
  const send = (prompt) => dispatch("subagent", { agent: "x", prompt })

  it("allows quote when it is question tool answer", () => assert.doesNotReject(send('Josh, 2001-04-07: "Only the blue ones"')))
  it("denies quote when Josh did not pick those words", () =>
    assert.rejects(send('Josh, 2001-04-07: "Only the red ones"'), /Only the red ones/))
})

describe("brief plugin", () => {
  const registered = async (plugin, value) => {
    const names = []
    const before = process.env.VOLLEY_BRIEF_PLUGINS

    if (value === undefined) delete process.env.VOLLEY_BRIEF_PLUGINS
    else process.env.VOLLEY_BRIEF_PLUGINS = value
    try {
      await plugin.setup({ tool: { hook: async (name) => { names.push(name) } } })
    } finally {
      process.env.VOLLEY_BRIEF_PLUGINS = before
    }

    return names
  }

  for (const plugin of [quoteGuard, followupCap]) {
    it(`${plugin.id} registers hook only when switched on`, async () => {
      assert.deepEqual(await registered(plugin, undefined), [])
      assert.deepEqual(await registered(plugin, "0"), [])
      assert.equal((await registered(plugin, "1")).length, 1)
    })
  }
})

describe("followup cap", async () => {
  const launch = (id, agent, prompt = "sweep the shed") =>
    subagent(id, { agent, prompt }, `<subagent sessionID="ses_${id}" state="completed">`)
  const resume = (number, sessionID) => subagent(`r${number}`, { sessionID, agent: "x", prompt: "more" })
  const resumes = (count, sessionID) => Array.from({ length: count }, (_, number) => resume(`${sessionID}${number}`, sessionID))
  const sessions = (keeperCount) => [
    gru("09:00:00", launch("k", "memory-keeper"), launch("c", "code-quality")),
    gru("09:01:00", ...resumes(keeperCount, "ses_k"), ...resumes(8, "ses_c")),
  ]
  const followUp = async (count, sessionID) =>
    (await guardFor(followupCap, sessions(count)))("subagent", { sessionID, prompt: "more" })

  it("allows sixth follow-up", () => assert.doesNotReject(followUp(5, "ses_k")))
  it("denies seventh follow-up", () => assert.rejects(followUp(6, "ses_k"), /fresh memory-keeper/))
  it("allows follow-up when agent type is another one", () => assert.doesNotReject(followUp(6, "ses_c")))
  it("allows follow-up when keeper has ledger", async () => {
    const ledger = launch("l", "memory-keeper", "Keep the tally.\nLedger: zz-tally.md")
    const dispatch = await guardFor(followupCap, [gru("09:00:00", ledger), gru("09:01:00", ...resumes(9, "ses_l"))])
    await assert.doesNotReject(dispatch("subagent", { sessionID: "ses_l", prompt: "one more row" }))
  })
})

describe("brief parser", () => {
  it("reads resumed session as SendMessage", () =>
    assert.deepEqual(briefsOf("task", { sessionID: "s", prompt: "p" }), [{ name: "SendMessage", input: { to: "s", message: "p" } }]))
  it("drops synthetic messages", () =>
    assert.deepEqual(claudeRows([{ type: "synthetic", time: { created: 0 }, text: "paint it" }]), []))
})
