import assert from "node:assert/strict"
import { describe, it } from "node:test"

import plugin, { savedIssueBody } from "../caps.js"

const long = "x".repeat(630)

describe("caps savedIssueBody", () => {
  it("reads the issue's description from JSON text content", () => {
    const content = JSON.stringify({ id: "SH-1", description: long, project: { description: "p" } })
    assert.equal(savedIssueBody({ content })?.length, 630)
  })

  it("reads a description on the result object", () => {
    assert.equal(savedIssueBody({ description: "body" }), "body")
  })

  it("finds nothing in plain text", () => {
    assert.equal(savedIssueBody({ content: "saved" }), null)
  })
})

describe("caps after save_issue", async () => {
  const handlers = {}
  await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  async function after(input, description) {
    const event = {
      tool: "linear_save_issue",
      status: "completed",
      input,
      result: { content: JSON.stringify({ id: "SH-1", description }) },
    }
    await handlers["execute.after"](event)

    return event.result.content
  }

  it("warns when a patch leaves the body over the cap", async () => {
    assert.match(await after({ id: "SH-1", patch: "replace a line" }, long), /^\[caps: The saved issue body is now 630 chars/)
  })

  it("passes a patch under the cap", async () => {
    assert.doesNotMatch(await after({ id: "SH-1", patch: "replace a line" }, "short"), /\[caps:/)
  })

  it("passes a state-only save", async () => {
    assert.doesNotMatch(await after({ id: "SH-1", state: "Done" }, long), /\[caps:/)
  })

  it("keeps the pre-check on a long description", async () => {
    assert.throws(() => handlers["execute.before"]({ tool: "linear_save_issue", input: { description: long } }), /the cap is 600/)
  })
})
