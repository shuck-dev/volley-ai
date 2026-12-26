// Gives the dispatcher git's list of the lines a memory-keeper's commits deleted, through the Claude hook script.
// It watches for the child session finishing, which covers foreground, background and swarm dispatches alike.

import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

import { Plugin } from "@opencode/plugin"

import { briefPluginsOn } from "./lib/brief-switch.js"
import { runHookScript } from "./lib/run-script.js"

const SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "..", "hooks", "deleted-lines-report.py")
const SCRIPT_TIMEOUT_MS = 60000
const FINISHED = ["session.idle", "session.execution.succeeded"]

function ask(input) {
  return runHookScript({ interpreter: "python3", script: SCRIPT, input, timeoutMs: SCRIPT_TIMEOUT_MS })
}

function lastReport(messages) {
  const message = messages.findLast((candidate) => candidate.type === "assistant")

  if (!message) return null
  const text = (message.content ?? []).filter((part) => part.type === "text").map((part) => part.text ?? "").join("\n")

  return { id: message.id, text }
}

export async function reportDeletions(context, childID, reported) {
  const info = await context.session.get({ sessionID: childID })

  if (info?.agent !== "memory-keeper" || !info.parentID) return
  const report = lastReport(await context.session.context({ sessionID: childID }))

  // Both finish events fire for one run, so each report is listed once.
  if (!report || reported.has(report.id)) return
  reported.add(report.id)

  // The script saves at SubagentStop and prints at a dispatcher event, so both run here.
  await ask({
    hook_event_name: "SubagentStop",
    agent_type: info.agent,
    agent_id: childID,
    session_id: info.parentID,
    last_assistant_message: report.text,
  })
  const answer = await ask({ hook_event_name: "PostToolUse", session_id: info.parentID })
  const listing = answer?.hookSpecificOutput?.additionalContext

  if (!listing) return
  await context.session.synthetic({ sessionID: info.parentID, text: listing, resume: false })
}

export default Plugin.define({
  id: "deleted-lines-report",
  async setup(context) {
    if (!briefPluginsOn()) return
    const reported = new Set()
    const controller = new AbortController()

    void (async () => {
      for await (const event of context.event.subscribe({ signal: controller.signal, types: FINISHED })) {
        const sessionID = event.data?.sessionID

        if (!sessionID) continue

        try {
          await reportDeletions(context, sessionID, reported)
        } catch {
          // Fails open, since the list is an extra and the report has already gone.
        }
      }
    })()

    return () => controller.abort()
  },
})
