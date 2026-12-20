// Runs hooks/cycle-capacity.py on Linear issue saves, so a save from OpenCode is capacity-checked as in Claude Code.
// Before a save it throws the hook's deny reason, and after a completed save it prepends the hook's running totals to the result.
// A script that fails, times out or prints nothing readable answers nothing, and the save goes ahead, as the hook does on its own errors.

import { spawn } from "node:child_process"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

import { Plugin } from "@opencode/plugin"

const CAPACITY_SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "..", "hooks", "cycle-capacity.py")
const SCRIPT_TIMEOUT_MS = 60000

// OpenCode names an MCP tool <server>_<tool>, and the hook expects Claude Code's mcp__<server>__<tool>.
// The names are case-sensitive, as the hook's are.
const HOOK_TOOL_NAMES = {
  linear_save_issue: "mcp__linear__save_issue",
  linear_CreateIssue: "mcp__linear__CreateIssue",
  linear_UpdateIssue: "mcp__linear__UpdateIssue",
  linear_BulkUpdateIssue: "mcp__linear__BulkUpdateIssue",
}

export function hookToolName(tool) {
  return Object.hasOwn(HOOK_TOOL_NAMES, tool) ? HOOK_TOOL_NAMES[tool] : null
}

// The hook's answer to one payload, or null when it fails, times out or prints something unreadable.
export function runHook(payload, script = CAPACITY_SCRIPT, timeoutMs = SCRIPT_TIMEOUT_MS) {
  return new Promise((resolve) => {
    let output = ""
    let child

    try {
      child = spawn("python3", [script], { timeout: timeoutMs })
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
    child.stdin.end(JSON.stringify(payload))
  })
}

function payloadFor(phase, event) {
  const toolName = hookToolName(event.tool)

  if (!toolName) return null

  return { hook_event_name: phase, tool_name: toolName, tool_input: event.input ?? {} }
}

export function createPlugin(script = CAPACITY_SCRIPT) {
  return Plugin.define({
    id: "cycle-capacity",
    async setup(context) {
      await context.tool.hook("execute.before", async (event) => {
        const payload = payloadFor("PreToolUse", event)

        if (!payload) return
        const output = (await runHook(payload, script))?.hookSpecificOutput

        if (output?.permissionDecision === "deny") throw new Error(output.permissionDecisionReason)
      })

      await context.tool.hook("execute.after", async (event) => {
        try {
          if (event.status !== "completed") return
          const payload = payloadFor("PostToolUse", event)

          if (!payload) return
          const totals = (await runHook(payload, script))?.hookSpecificOutput?.additionalContext

          if (typeof totals !== "string" || totals.length === 0) return
          const result = event.result
          const content = typeof result?.content === "string" ? result.content : ""

          event.result = { ...result, content: `[${totals}]\n` + content }
        } catch {}
      })
    },
  })
}

export default createPlugin()
