import assert from "node:assert/strict"
import { describe, it } from "node:test"

import { prependToResult } from "../lib/tool-result.js"

describe("tool result", () => {
  it("gets text ahead of content when text is prepended", () => {
    const event = { result: { content: "saved", other: 1 } }

    prependToResult(event, "[note]\n")
    assert.deepEqual(event.result, { content: "[note]\nsaved", other: 1 })
  })

  it("gets text as content when it had none", () => {
    const event = { result: {} }

    prependToResult(event, "[note]\n")
    assert.equal(event.result.content, "[note]\n")
  })
})
