import assert from "node:assert/strict"
import { describe, it } from "node:test"

import plugin, { payloadFor } from "../prose-rules.js"

const handlers = {}

await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

const before = (tool, input) => handlers["execute.before"]({ tool, input })

describe("prose-rules plugin", () => {
  it("throws for a PR body with a hit", async () => {
    await assert.rejects(before("bash", { command: "gh pr create -t ok -b 'It works!'" }), /exclamation/)
  })

  it("throws for an issue description with a hit", async () => {
    await assert.rejects(before("linear_CreateIssue", { title: "ok", description: "Moved it in order to reach it." }), /filler/)
  })

  it("passes clean text", async () => {
    await before("bash", { command: "gh pr create -t 'feat!: drop it' -b 'The dial turns.'" })
    await before("linear_UpdateIssue", { description: "The dial turns." })
  })

  it("leaves other tools alone", () => {
    assert.equal(payloadFor({ tool: "write", input: { content: "It works!" } }), null)
    assert.equal(payloadFor({ tool: "bash", input: { command: "ls" } }), null)
    assert.equal(payloadFor({ tool: "linear_PostComment", input: { body: "It works!" } }), null)
  })
})
