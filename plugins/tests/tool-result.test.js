import assert from "node:assert/strict"
import { describe, it } from "node:test"

import { prependToResult } from "../lib/tool-result.js"

describe("prependToResult", () => {
  it("puts the text ahead of the content", () => {
    const event = { result: { content: "saved", other: 1 } }

    prependToResult(event, "[note]\n")
    assert.deepEqual(event.result, { content: "[note]\nsaved", other: 1 })
  })

  it("starts a result with no content", () => {
    const event = { result: {} }

    prependToResult(event, "[note]\n")
    assert.equal(event.result.content, "[note]\n")
  })
})
