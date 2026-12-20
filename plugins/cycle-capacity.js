// Linear saves from OpenCode get the same capacity check as Claude Code's by running the one hook script.

import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

import { Plugin } from "@opencode/plugin"

import { runHookScript } from "./lib/run-script.js"
import { prependToResult } from "./lib/tool-result.js"

const CAPACITY_SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "..", "hooks", "cycle-capacity.py")
const INTERPRETER = "python3"
const SCRIPT_TIMEOUT_MS = 60000
const PRE_TOOL_USE = "PreToolUse"
const POST_TOOL_USE = "PostToolUse"

// OpenCode names an MCP tool <server>_<tool>, and the hook expects Claude Code's mcp__<server>__<tool>.
const HOOK_TOOL_NAMES = {
  linear_save_issue: "mcp__linear__save_issue",
  linear_CreateIssue: "mcp__linear__CreateIssue",
  linear_UpdateIssue: "mcp__linear__UpdateIssue",
  linear_BulkUpdateIssue: "mcp__linear__BulkUpdateIssue",
}

// The payload the hook reads, or null when the event is not a Linear save the hook gates or carries no input.
export function payloadFor(phase, event) {
  if (!Object.hasOwn(HOOK_TOOL_NAMES, event.tool) || !event.input) return null

  return { hook_event_name: phase, tool_name: HOOK_TOOL_NAMES[event.tool], tool_input: event.input }
}

export function createPlugin(script = CAPACITY_SCRIPT) {
  const answerTo = async (payload) =>
    (await runHookScript({ interpreter: INTERPRETER, script, input: payload, timeoutMs: SCRIPT_TIMEOUT_MS }))?.hookSpecificOutput

  return Plugin.define({
    id: "cycle-capacity",
    async setup(context) {
      await context.tool.hook("execute.before", async (event) => {
        const payload = payloadFor(PRE_TOOL_USE, event)

        if (!payload) return
        const answer = await answerTo(payload)

        if (answer?.permissionDecision === "deny") throw new Error(answer.permissionDecisionReason)
      })

      await context.tool.hook("execute.after", async (event) => {
        if (event.status !== "completed") return
        const payload = payloadFor(POST_TOOL_USE, event)

        if (!payload) return
        const totals = (await answerTo(payload))?.additionalContext

        if (typeof totals === "string" && totals.length > 0) prependToResult(event, `[${totals}]\n`)
      })
    },
  })
}

export default createPlugin()
