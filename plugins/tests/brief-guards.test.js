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

describe("josh-quote-guard plugin", async () => {
  const dispatch = await guardFor(quoteGuard, SESSION)
  const send = (prompt) => dispatch("subagent", { agent: "code-quality", prompt })
  const blocked = (label, prompt, reason) => it(label, () => assert.rejects(send(prompt), reason))
  const passes = (label, prompt) => it(label, () => assert.doesNotReject(send(prompt)))

  passes("a real quote", 'Josh, 2001-04-07: "and the lamp too"')
  passes("the on PR form", 'Josh, 2001-04-07, on PR #12: "paint the north fence"')
  passes("an earlier session", 'Josh, 2001-03-02: "the kettle lives on the left shelf"')
  passes("a claim with no quote", "Josh approved it.")
  passes("a quote inside code", 'Write `Josh, 2001-04-07: "their words"` in the brief.')
  passes("an ordinary brief", "Review the diff and report each finding.")
  blocked("a made-up quote", 'Josh, 2001-04-07: "tar the whole roof"', /No message from Josh on 2001-04-07/)
  blocked("a cut word, offering the message", 'Josh, 2001-04-07: "and the lamp to"', /Josh, 2001-04-07: "and the lamp too"/)
  passes("a trailing ellipsis", 'Josh, 2001-04-07: "paint the north ..."')
  blocked("a tail after a dotted inner quote", 'Josh, 2001-04-07: "paint the ".oak" drawer"', /drawer/)
  blocked("a two-word piece", 'Josh, 2001-04-07: "paint the ... north fence"', /No message from Josh/)

  it("checks each swarm minion and a resumed session", async () => {
    const made = 'Josh, 2001-04-07: "tar the whole roof"'
    const minions = [{ agent: "verifier", task: "fine" }, { agent: "verifier", task: made }]
    await assert.rejects(dispatch("swarm_dispatch", { minions }), /tar the whole roof/)
    await assert.rejects(dispatch("subagent", { sessionID: "ses_1", prompt: made }), /tar the whole roof/)
  })

  it("lets a minion's own dispatch and other tools pass", async () => {
    const child = await guardFor(quoteGuard, SESSION, "ses_parent")
    await assert.doesNotReject(child("subagent", { agent: "x", prompt: 'Josh, 2001-04-07: "tar the whole roof"' }))
    await assert.doesNotReject(dispatch("shell", { command: "echo Josh" }))
  })

  it("does not count a prompt one of our plugins sent", async () => {
    let sent
    await promptAsPlugin({ session: { prompt: async (input) => { sent = input } } }, "ses_main", "the shed is open")
    const message = { ...josh("09:00:00", sent.text), metadata: sent.metadata }
    const guard = await guardFor(quoteGuard, [...SESSION, message])
    await assert.rejects(guard("subagent", { agent: "x", prompt: 'Josh, 2001-04-07: "the shed is open"' }), /shed/)
  })

  it("fails open on a session it cannot read", async () => {
    const guard = await guardFor(quoteGuard, [null])
    await assert.doesNotReject(guard("subagent", { agent: "x", prompt: 'Josh, 2001-04-07: "tar the whole roof"' }))
  })
})

describe("josh-quote-guard plugin with a question tool answer", async () => {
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

  it("accepts the answer", () => assert.doesNotReject(send('Josh, 2001-04-07: "Only the blue ones"')))
  it("rejects words he did not pick", () =>
    assert.rejects(send('Josh, 2001-04-07: "Only the red ones"'), /Only the red ones/))
})

describe("brief plugins off switch", () => {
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
    it(`${plugin.id} does nothing unless switched on`, async () => {
      assert.deepEqual(await registered(plugin, undefined), [])
      assert.deepEqual(await registered(plugin, "0"), [])
      assert.equal((await registered(plugin, "1")).length, 1)
    })
  }
})

describe("followup-cap plugin", async () => {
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

  it("allows the sixth", () => assert.doesNotReject(followUp(5, "ses_k")))
  it("denies the seventh", () => assert.rejects(followUp(6, "ses_k"), /fresh memory-keeper/))
  it("ignores other agents", () => assert.doesNotReject(followUp(6, "ses_c")))
  it("leaves a ledger keeper uncapped", async () => {
    const ledger = launch("l", "memory-keeper", "Keep the tally.\nLedger: zz-tally.md")
    const dispatch = await guardFor(followupCap, [gru("09:00:00", ledger), gru("09:01:00", ...resumes(9, "ses_l"))])
    await assert.doesNotReject(dispatch("subagent", { sessionID: "ses_l", prompt: "one more row" }))
  })
})

describe("brief tool calls", () => {
  it("names a resumed session SendMessage", () =>
    assert.deepEqual(briefsOf("task", { sessionID: "s", prompt: "p" }), [{ name: "SendMessage", input: { to: "s", message: "p" } }]))
  it("drops synthetic messages", () =>
    assert.deepEqual(claudeRows([{ type: "synthetic", time: { created: 0 }, text: "paint it" }]), []))
})
