import assert from "node:assert/strict"
import { mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after, describe, it } from "node:test"

import { runHookScript } from "../lib/run-script.js"

const work = mkdtempSync(join(tmpdir(), "run-script-"))

after(() => rmSync(work, { recursive: true, force: true }))

function script(name, body) {
  const path = join(work, name)

  writeFileSync(path, body)

  return path
}

const run = (path, timeoutMs = 5000) => runHookScript({ interpreter: "python3", script: path, input: { a: 1 }, timeoutMs })

describe("hook script runner", () => {
  it("parses stdout when script reads stdin", async () => {
    const echo = script("echo.py", "import sys\nsys.stdout.write(sys.stdin.read())\n")

    assert.deepEqual(await run(echo), { a: 1 })
  })

  it("resolves null when script exits non-zero", async () => {
    assert.equal(await run(script("exit.py", "print('{}')\nraise SystemExit(1)\n")), null)
  })

  it("resolves null when output is not JSON", async () => {
    assert.equal(await run(script("text.py", "print('hello')\n")), null)
  })

  it("resolves null when script times out", async () => {
    assert.equal(await run(script("slow.py", "import time\ntime.sleep(30)\n"), 200), null)
  })

  it("resolves null when interpreter is missing", async () => {
    assert.equal(await runHookScript({ interpreter: "no-such-interpreter", script: "x", input: {}, timeoutMs: 1000 }), null)
  })

  it("parses stdout when script never reads stdin", async () => {
    assert.deepEqual(await run(script("deaf.py", "print('{}')\n")), {})
  })
})
