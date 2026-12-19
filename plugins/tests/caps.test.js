import assert from "node:assert/strict"
import { describe, it } from "node:test"

import plugin, { fullBodies, savedIssueBody } from "../caps.js"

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

describe("caps on the renamed Linear tools", async () => {
  const handlers = {}
  await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  const before = (tool, input) => () => handlers["execute.before"]({ tool, input })
  const longComment = "c".repeat(330)

  for (const tool of ["linear_save_issue", "linear_CreateIssue", "linear_UpdateIssue"]) {
    it(`${tool} denies a description over the cap`, () => {
      assert.throws(before(tool, { description: long }), /Issue body is 630 chars/)
    })

    it(`${tool} passes a short description`, () => {
      assert.doesNotThrow(before(tool, { description: "short" }))
    })
  }

  it("UpdateIssue denies a replace operation over the cap", () => {
    assert.throws(before("linear_UpdateIssue", { description: [{ type: "replace", value: long }] }), /Issue body is 630 chars/)
  })

  it("UpdateIssue does not measure a patch operation before the call", () => {
    assert.doesNotThrow(before("linear_UpdateIssue", { description: [{ type: "patch", value: long }] }))
  })

  it("BulkUpdateIssue is not an issue save", () => {
    assert.doesNotThrow(before("linear_BulkUpdateIssue", { description: long }))
  })

  for (const tool of ["linear_BulkPostComment", "linear_BulkEditComment"]) {
    it(`${tool} is not a comment tool`, () => {
      assert.doesNotThrow(before(tool, { body: longComment }))
    })
  }

  for (const tool of ["linear_createissue", "linear_updateissue", "linear_postcomment", "linear_editcomment"]) {
    it(`${tool} is another tool`, () => {
      assert.doesNotThrow(before(tool, { description: long, body: longComment }))
    })
  }

  for (const tool of ["linear_save_comment", "linear_PostComment", "linear_EditComment"]) {
    it(`${tool} denies a body over the cap`, () => {
      assert.throws(before(tool, { body: longComment }), /Comment body is 330 chars/)
    })

    it(`${tool} passes a short body`, () => {
      assert.doesNotThrow(before(tool, { body: "short" }))
    })
  }

  it("denies a long inline review comment", () => {
    const command = `gh api repos/o/r/pulls/1/reviews -X POST -d '{"body":"${"b".repeat(330)}"}'`
    assert.throws(before("bash", { command }), /An inline review comment is 330 chars/)
  })

  it("warns after an UpdateIssue whose result carries a long description", async () => {
    const event = {
      tool: "linear_UpdateIssue",
      status: "completed",
      input: { description: [{ type: "patch", value: "diff" }] },
      result: { content: JSON.stringify({ id: "SH-1", description: long }) },
    }
    await handlers["execute.after"](event)
    assert.match(event.result.content, /^\[caps: The saved issue body is now 630 chars/)
  })

  it("fullBodies reads a string, replace values and nothing else", () => {
    assert.deepEqual(fullBodies("a"), ["a"])
    assert.deepEqual(fullBodies([{ type: "replace", value: "b" }, { type: "patch", value: "c" }]), ["b"])
    assert.deepEqual(fullBodies(undefined), [])
  })
})
