import assert from "node:assert/strict"
import { mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after, describe, it } from "node:test"

import { prependToResult, runHookScript } from "../lib/hook-runner.js"

const work = mkdtempSync(join(tmpdir(), "hook-runner-"))

after(() => rmSync(work, { recursive: true, force: true }))

function script(name, body) {
  const path = join(work, name)

  writeFileSync(path, body)

  return path
}

const run = (path, timeoutMs = 5000) => runHookScript({ interpreter: "python3", script: path, input: { a: 1 }, timeoutMs })

describe("runHookScript", () => {
  it("parses the stdout of a script that read the stdin", async () => {
    const echo = script("echo.py", "import sys\nsys.stdout.write(sys.stdin.read())\n")

    assert.deepEqual(await run(echo), { a: 1 })
  })

  it("resolves null on a non-zero exit", async () => {
    assert.equal(await run(script("exit.py", "print('{}')\nraise SystemExit(1)\n")), null)
  })

  it("resolves null on output that is not JSON", async () => {
    assert.equal(await run(script("text.py", "print('hello')\n")), null)
  })

  it("resolves null on a timeout", async () => {
    assert.equal(await run(script("slow.py", "import time\ntime.sleep(30)\n"), 200), null)
  })

  it("resolves null when the interpreter is missing", async () => {
    assert.equal(await runHookScript({ interpreter: "no-such-interpreter", script: "x", input: {}, timeoutMs: 1000 }), null)
  })

  it("survives a script that never reads its stdin", async () => {
    assert.deepEqual(await run(script("deaf.py", "print('{}')\n")), {})
  })
})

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
