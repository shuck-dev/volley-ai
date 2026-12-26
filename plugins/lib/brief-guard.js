// Builds a plugin that runs one brief hook on every subagent brief the main session sends.

import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

import { Plugin } from "@opencode/plugin"

import { briefPluginsOn } from "./brief-switch.js"
import { SUBAGENT_TOOLS, claudeCall, withTranscript } from "./claude-transcript.js"
import { runHookScript } from "./run-script.js"

const HOOKS = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "hooks")
const SCRIPT_TIMEOUT_MS = 30000

// Every brief a tool call carries, as Claude Code tool calls.
export function briefsOf(tool, input) {
  if (SUBAGENT_TOOLS.has(tool)) return [claudeCall(input)]

  if (tool !== "swarm_dispatch" || !Array.isArray(input?.minions)) return []

  return input.minions.map((minion) => claudeCall({ agent: minion?.agent, prompt: minion?.task }))
}

async function readSession(context, sessionID) {
  try {
    const info = await context.session.get({ sessionID })

    return { isChild: Boolean(info?.parentID), messages: await context.session.context({ sessionID }) }
  } catch {
    return null
  }
}

// Any failure to read or rewrite the session lets the call through.
async function denialReason(script, event, messages) {
  try {
    const briefs = briefsOf(event.tool, event.input)

    return await withTranscript(messages, (path) => denialOf(script, briefs, event, path))
  } catch {
    return null
  }
}

async function denialOf(script, briefs, event, transcriptPath) {
  for (const brief of briefs) {
    const payload = {
      hook_event_name: "PreToolUse",
      tool_name: brief.name,
      tool_input: brief.input,
      tool_use_id: event.id,
      transcript_path: transcriptPath,
    }
    const answer = await runHookScript({ interpreter: "python3", script, input: payload, timeoutMs: SCRIPT_TIMEOUT_MS })
    const output = answer?.hookSpecificOutput

    if (output?.permissionDecision === "deny") return output.permissionDecisionReason
  }

  return null
}

export function createBriefGuard(id, scriptName) {
  const script = join(HOOKS, scriptName)

  return Plugin.define({
    id,
    async setup(context) {
      if (!briefPluginsOn()) return
      await context.tool.hook("execute.before", async (event) => {
        if (!SUBAGENT_TOOLS.has(event.tool) && event.tool !== "swarm_dispatch") return
        const session = await readSession(context, event.sessionID)

        // A minion's own dispatches pass, as in Claude Code.
        if (!session || session.isChild) return
        const reason = await denialReason(script, event, session.messages)

        if (reason) throw new Error(reason)
      })
    },
  })
}
