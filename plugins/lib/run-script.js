// Shared by the plugins that port a Claude Code hook script, so each runs it and reads its answer the same way.

import { spawn } from "node:child_process"

function parseJson(text) {
  try {
    return JSON.parse(text)
  } catch {
    return null
  }
}

// Runs `interpreter script` with `input` as JSON on stdin and resolves its stdout parsed as JSON.
// It never rejects: a spawn error, a non-zero exit, a timeout or output that is not JSON all resolve null.
export function runHookScript({ interpreter, script, input, timeoutMs }) {
  return new Promise((resolve) => {
    let output = ""
    let child

    try {
      child = spawn(interpreter, [script], { timeout: timeoutMs })
    } catch {
      return resolve(null)
    }
    child.stderr.resume()
    child.stdout.on("data", (chunk) => { output += chunk })
    child.on("error", () => resolve(null))
    child.on("close", (code) => resolve(code === 0 ? parseJson(output) : null))
    child.stdin.on("error", () => {})
    child.stdin.end(JSON.stringify(input))
  })
}
