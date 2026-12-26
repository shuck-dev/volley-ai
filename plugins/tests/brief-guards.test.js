import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after, describe, it } from "node:test"

import deletedLines, { reportDeletions } from "../deleted-lines-report.js"
import followupCap from "../followup-cap.js"
import quoteGuard from "../josh-quote-guard.js"
import { briefsOf } from "../lib/brief-guard.js"
import { claudeRows } from "../lib/claude-transcript.js"
import briefShape from "../memory-brief-shape.js"

const at = (clock) => Date.parse(`2026-12-23T${clock}Z`)
const josh = (clock, text) => ({ type: "user", id: clock, time: { created: at(clock) }, text })
const gru = (clock, ...content) => ({ type: "assistant", id: clock, time: { created: at(clock) }, content })
const prose = (text) => ({ type: "text", text })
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

const SESSION = [
  josh("15:19:35", "y"),
  gru("15:23:35", prose("Shall I add those three questions?")),
  josh("15:24:09", "and gap y"),
]

describe("josh-quote-guard plugin", async () => {
  const dispatch = await guardFor(quoteGuard, SESSION)
  const send = (prompt) => dispatch("subagent", { agent: "code-quality", prompt })
  const blocked = (label, prompt, reason) => it(label, () => assert.rejects(send(prompt), reason))
  const passes = (label, prompt) => it(label, () => assert.doesNotReject(send(prompt)))

  blocked("a claim with no quote", "Josh approved it.", /with no quote/)
  blocked("a case variant", "JOSH SAID so.", /with no quote/)
  blocked("an answer before the question", 'Josh, 2026-12-23T15:19Z: "y"', /before your last question/)
  blocked("part of a message", 'Josh, 2026-12-23T15:24Z: "gap y"', /no message from Josh/)
  blocked("a wrong time", 'Josh, 2026-12-23T15:30Z: "and gap y"', /was not sent at/)
  passes("a real quote", 'Josh approved: Josh, 2026-12-23T15:24Z: "and gap y"')
  passes("a conditional", "When Josh says bubble X, run bubble.")

  it("checks each swarm minion and a resumed session", async () => {
    const minions = [{ agent: "verifier", task: "fine" }, { agent: "verifier", task: "Josh agreed." }]
    await assert.rejects(dispatch("swarm_dispatch", { minions }), /with no quote/)
    await assert.rejects(dispatch("subagent", { sessionID: "ses_1", prompt: "Josh agreed." }), /with no quote/)
  })

  it("lets a minion's own dispatch and other tools pass", async () => {
    const child = await guardFor(quoteGuard, SESSION, "ses_parent")
    await assert.doesNotReject(child("subagent", { agent: "x", prompt: "Josh agreed." }))
    await assert.doesNotReject(dispatch("shell", { command: "echo Josh said" }))
  })

  it("does not count a plugin's prompt as Josh", async () => {
    const report = "Zaphod (verifier) reporting on X:\n\nyes"
    const guard = await guardFor(quoteGuard, [josh("15:00:00", report)])
    await assert.rejects(
      guard("subagent", { agent: "x", prompt: `Josh, 2026-12-23T15:00Z: "${report}"` }),
      /no message from Josh/,
    )
  })

  it("counts a question tool as a question", async () => {
    const asked = gru("15:25:00", { type: "tool", id: "q", name: "question", state: { status: "completed", input: {} } })
    const guard = await guardFor(quoteGuard, [...SESSION, asked])
    await assert.rejects(
      guard("subagent", { agent: "x", prompt: 'Josh, 2026-12-23T15:24Z: "and gap y"' }),
      /before your last question/,
    )
  })
})

describe("followup-cap plugin", async () => {
  const launch = (id, agent) => subagent(id, { agent, prompt: "go" }, `<subagent sessionID="ses_${id}" state="completed">`)
  const resume = (number, sessionID) => subagent(`r${number}`, { sessionID, agent: "x", prompt: "more" })
  const resumes = (count, sessionID) => Array.from({ length: count }, (_, number) => resume(`${sessionID}${number}`, sessionID))
  const history = (keeperCount) => [
    gru("15:00:00", launch("k", "memory-keeper"), launch("c", "code-quality")),
    gru("15:01:00", ...resumes(keeperCount, "ses_k"), ...resumes(8, "ses_c")),
  ]
  const followUp = async (count, sessionID) =>
    (await guardFor(followupCap, history(count)))("subagent", { sessionID, prompt: "more" })

  it("allows the sixth", () => assert.doesNotReject(followUp(5, "ses_k")))
  it("denies the seventh", () => assert.rejects(followUp(6, "ses_k"), /fresh memory-keeper/))
  it("ignores other agents", () => assert.doesNotReject(followUp(6, "ses_c")))
})

describe("memory-brief-shape plugin", async () => {
  const dispatch = await guardFor(briefShape, SESSION)
  const keeper = (prompt, agent = "memory-keeper") => dispatch("subagent", { agent, prompt })

  it("denies a brief with no parts", () => assert.rejects(keeper("Land this."), /takes this shape/))
  it("passes both parts", () => assert.doesNotReject(keeper("Josh's words: none\nMine: land this")))
  it("leaves other agents", () => assert.doesNotReject(keeper("Land this.", "verifier")))
})

describe("brief tool calls", () => {
  it("names a resumed session SendMessage", () =>
    assert.deepEqual(briefsOf("task", { sessionID: "s", prompt: "p" }), [{ name: "SendMessage", input: { to: "s", message: "p" } }]))
  it("drops synthetic messages", () =>
    assert.deepEqual(claudeRows([{ type: "synthetic", time: { created: 0 }, text: "y" }]), []))
})

describe("deleted-lines-report plugin", () => {
  const work = mkdtempSync(join(tmpdir(), "deleted-lines-plugin-"))
  const bank = join(work, "bank")
  // A commit hook leaves git variables set that would point the scratch repository at this one.
  for (const name of ["GIT_DIR", "GIT_INDEX_FILE", "GIT_WORK_TREE", "GIT_PREFIX"]) delete process.env[name]
  const git = (...args) => execFileSync("git", ["-C", bank, "-c", "user.name=t", "-c", "user.email=t@t", ...args], { encoding: "utf8" })

  execFileSync("git", ["init", "-q", bank])
  writeFileSync(join(bank, "node.md"), "keep\nlost rule\n")
  git("add", "node.md")
  git("commit", "-qm", "first")
  writeFileSync(join(bank, "node.md"), "keep\n")
  git("commit", "-qam", "second")
  const hash = git("rev-parse", "--short", "HEAD").trim()
  process.env.VOLLEY_MEMORY_BANKS = bank
  process.env.VOLLEY_DELETED_LINES_DIR = join(work, "state")

  after(() => rmSync(work, { recursive: true, force: true }))

  async function run(agent, reported = new Set()) {
    const sent = []
    const context = {
      session: {
        get: async () => ({ agent, parentID: "ses_main" }),
        context: async () => [gru("15:00:00", prose(`Landed ${hash}.`))],
        synthetic: async (input) => { sent.push(input) },
      },
    }
    await reportDeletions(context, "ses_child", reported)
    await reportDeletions(context, "ses_child", reported)

    return sent
  }

  it("sends the dispatcher the list once", async () => {
    const sent = await run("memory-keeper")
    assert.equal(sent.length, 1)
    assert.equal(sent[0].sessionID, "ses_main")
    assert.match(sent[0].text, /node\.md:2: lost rule/)
  })

  it("ignores other agents", async () => assert.deepEqual(await run("verifier"), []))
  it("has a plugin id", () => assert.equal(deletedLines.id, "deleted-lines-report"))
})
