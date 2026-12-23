// OpenCode gets the same prose rules as Claude Code by running the one hook script.

import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

import { Plugin } from "@opencode/plugin"

import { runHookScript } from "./lib/run-script.js"

const RULES_SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "..", "hooks", "prose-rules.py")
const SCRIPT_TIMEOUT_MS = 10000

// OpenCode names an MCP tool <server>_<tool>, and the hook expects Claude Code's names.
const HOOK_TOOL_NAMES = {
  bash: "Bash",
  linear_save_issue: "mcp__linear__save_issue",
  linear_CreateIssue: "mcp__linear__CreateIssue",
  linear_UpdateIssue: "mcp__linear__UpdateIssue",
}

// The payload the hook reads, or null when the event carries no PR or issue text.
export function payloadFor(event, directory) {
  if (!Object.hasOwn(HOOK_TOOL_NAMES, event.tool) || !event.input) return null
  if (event.tool === "bash" && !/\bpr\b/.test(event.input.command ?? "")) return null

  return { tool_name: HOOK_TOOL_NAMES[event.tool], cwd: event.input.workdir ?? directory, tool_input: event.input }
}

export default Plugin.define({
  id: "prose-rules",
  async setup(context) {
    await context.tool.hook("execute.before", async (event) => {
      const payload = payloadFor(event, context.directory ?? process.cwd())

      if (!payload) return
      const answer = await runHookScript({ interpreter: "python3", script: RULES_SCRIPT, input: payload, timeoutMs: SCRIPT_TIMEOUT_MS })
      const output = answer?.hookSpecificOutput

      if (output?.permissionDecision === "deny") throw new Error(output.permissionDecisionReason)
    })
  },
})
