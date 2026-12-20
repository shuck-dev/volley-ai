// Shared by the plugins that port a Claude Code hook script, so each runs it and reads its answer the same way.

import { spawn } from "node:child_process"

// Runs `interpreter script` with `input` as JSON on stdin and resolves its stdout parsed as JSON.
// It never rejects: a spawn error, a non-zero exit, a timeout or output that is not JSON all resolve null.
export function runHookScript({ interpreter, script, input, timeoutMs }) {
  return new Promise((resolve) => {
    let output = ""
    let child

    try {
      child = spawn(interpreter, [script], { timeout: timeoutMs })
    } catch {
      resolve(null)

      return
    }
    child.stderr.resume()
    child.stdout.on("data", (chunk) => { output += chunk })
    child.on("error", () => resolve(null))
    child.on("close", (code) => {
      if (code !== 0) return resolve(null)

      try {
        resolve(JSON.parse(output))
      } catch {
        resolve(null)
      }
    })
    child.stdin.on("error", () => {})
    child.stdin.end(JSON.stringify(input))
  })
}

// Puts text ahead of the content the agent reads from a completed tool result.
export function prependToResult(event, text) {
  const result = event.result
  const content = typeof result?.content === "string" ? result.content : ""

  event.result = { ...result, content: text + content }
}
