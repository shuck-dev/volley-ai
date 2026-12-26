import assert from "node:assert/strict"
import { describe, it } from "node:test"

import plugin, { fullBodies, savedIssueBody } from "../caps.js"

const long = "x".repeat(630)

describe("caps plugin", () => {
  it("reads issue description when content is JSON text", () => {
    const content = JSON.stringify({ id: "SH-1", description: long, project: { description: "p" } })
    assert.equal(savedIssueBody({ content })?.length, 630)
  })

  it("reads description when result object holds it", () => {
    assert.equal(savedIssueBody({ description: "body" }), "body")
  })

  it("finds no description when content is plain text", () => {
    assert.equal(savedIssueBody({ content: "saved" }), null)
  })
})

describe("caps plugin", async () => {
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

  it("warns when patch leaves body over cap", async () => {
    assert.match(await after({ id: "SH-1", patch: "replace a line" }, long), /^\[caps: The saved issue body is now 630 chars/)
  })

  it("passes patch when body is under cap", async () => {
    assert.doesNotMatch(await after({ id: "SH-1", patch: "replace a line" }, "short"), /\[caps:/)
  })

  it("passes save when only state changes", async () => {
    assert.doesNotMatch(await after({ id: "SH-1", state: "Done" }, long), /\[caps:/)
  })

  it("denies save when description is over cap", async () => {
    assert.throws(() => handlers["execute.before"]({ tool: "linear_save_issue", input: { description: long } }), /the cap is 600/)
  })
})

describe("caps plugin", async () => {
  const handlers = {}
  await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  const before = (tool, input) => () => handlers["execute.before"]({ tool, input })
  const longComment = "c".repeat(330)

  for (const tool of ["linear_save_issue", "linear_CreateIssue", "linear_UpdateIssue"]) {
    it(`denies ${tool} when description is over cap`, () => {
      assert.throws(before(tool, { description: long }), /Issue body is 630 chars/)
    })

    it(`passes ${tool} when description is short`, () => {
      assert.doesNotThrow(before(tool, { description: "short" }))
    })
  }

  it("denies UpdateIssue when replace operation is over cap", () => {
    assert.throws(before("linear_UpdateIssue", { description: [{ type: "replace", value: long }] }), /Issue body is 630 chars/)
  })

  it("passes UpdateIssue before call when patch operation is over cap", () => {
    assert.doesNotThrow(before("linear_UpdateIssue", { description: [{ type: "patch", value: long }] }))
  })

  it("passes BulkUpdateIssue when description is over cap", () => {
    assert.doesNotThrow(before("linear_BulkUpdateIssue", { description: long }))
  })

  for (const tool of ["linear_BulkPostComment", "linear_BulkEditComment"]) {
    it(`ignores ${tool} when comment body is over cap`, () => {
      assert.doesNotThrow(before(tool, { body: longComment }))
    })
  }

  for (const tool of ["linear_createissue", "linear_updateissue", "linear_postcomment", "linear_editcomment"]) {
    it(`ignores near miss ${tool} when text is over cap`, () => {
      assert.doesNotThrow(before(tool, { description: long, body: longComment }))
    })
  }

  for (const tool of ["linear_save_comment", "linear_PostComment", "linear_EditComment"]) {
    it(`denies ${tool} when comment body is over cap`, () => {
      assert.throws(before(tool, { body: longComment }), /Comment body is 330 chars/)
    })

    it(`passes ${tool} when comment body is short`, () => {
      assert.doesNotThrow(before(tool, { body: "short" }))
    })
  }

  it("denies inline review comment when it is over cap", () => {
    const command = `gh api repos/o/r/pulls/1/reviews -X POST -d '{"body":"${"b".repeat(330)}"}'`
    assert.throws(before("bash", { command }), /An inline review comment is 330 chars/)
  })

  it("warns when UpdateIssue result carries long description", async () => {
    const event = {
      tool: "linear_UpdateIssue",
      status: "completed",
      input: { description: [{ type: "patch", value: "diff" }] },
      result: { content: JSON.stringify({ id: "SH-1", description: long }) },
    }
    await handlers["execute.after"](event)
    assert.match(event.result.content, /^\[caps: The saved issue body is now 630 chars/)
  })

  it("reads full bodies only from string and replace operations", () => {
    assert.deepEqual(fullBodies("a"), ["a"])
    assert.deepEqual(fullBodies([{ type: "replace", value: "b" }, { type: "patch", value: "c" }]), ["b"])
    assert.deepEqual(fullBodies(undefined), [])
  })
})
