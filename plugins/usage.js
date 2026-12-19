// Logs memory-bank reads, skill loads and bash reads to usage/usage.jsonl from OpenCode.
// It runs scripts/memory/usage-hook.sh with a Claude payload so naming and path rules live once.

import { spawn } from "node:child_process"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"
import { Plugin } from "@opencode/plugin"

const HOOK =
  process.env.VOLLEY_USAGE_HOOK ||
  join(dirname(fileURLToPath(import.meta.url)), "..", "scripts", "memory", "usage-hook.sh")
const HOOK_TIMEOUT_MS = 5000
const GOLDEN_BANK = process.env.VOLLEY_USAGE_GOLDEN || "/home/josh/gamedev/volley-ai"
const WORKING_BANK =
  process.env.VOLLEY_USAGE_WORKING || "/home/josh/.claude/projects/-home-josh-gamedev-volley/memory"
const BASH_READ = /\b(?:cat|head|tail)\b/

function insideBank(path) {
  return [GOLDEN_BANK, WORKING_BANK].some((bank) => {
    const root = bank.endsWith("/") ? bank : `${bank}/`

    return path.startsWith(root)
  })
}

function runHook(payload) {
  return new Promise((resolve) => {
    try {
      const child = spawn("bash", [HOOK], { env: process.env, timeout: HOOK_TIMEOUT_MS })
      child.stdout.resume()
      child.stderr.resume()
      child.on("error", () => resolve(false))
      child.on("close", () => resolve(true))
      child.stdin.on("error", () => {})
      child.stdin.end(JSON.stringify(payload))
    } catch {
      resolve(false)
    }
  })
}

function workingDirectory(context, event) {
  return event.cwd ?? context.directory ?? context.location?.directory ?? process.cwd()
}

// The OpenCode child session is the subagent invocation, so its id becomes agent_id and the root session stays session.
async function sessionIdentity(context, cache, sessionID) {
  if (!sessionID) return { session: "", subagent: false, agentID: "" }
  if (cache.has(sessionID)) return cache.get(sessionID)
  if (typeof context.session?.get !== "function") return { session: sessionID, subagent: false, agentID: "" }

  let current = sessionID
  let subagent = false
  let complete = true
  const seen = new Set()

  try {
    for (let depth = 0; depth < 8 && !seen.has(current); depth++) {
      seen.add(current)
      const info = await context.session.get({ sessionID: current })

      if (!info?.parentID) break
      subagent = true
      current = info.parentID
    }
  } catch {
    // Keep the deepest parent found before the failed lookup.
    complete = false
  }

  const identity = { session: current, subagent, agentID: subagent ? sessionID : "" }

  if (complete) cache.set(sessionID, identity)

  return identity
}

export default Plugin.define({
  id: "usage",
  async setup(context) {
    const sessions = new Map()

    await context.tool.hook("execute.after", async (event) => {
      try {
        if (event.status !== "completed") return
        const tool = String(event.tool ?? "").toLowerCase()
        const args = event.input ?? {}
        let payload

        if (tool === "read") {
          const path = args.path ?? args.filePath

          if (typeof path !== "string" || !path || !path.endsWith(".md") || !insideBank(path)) return
          payload = { tool_name: "Read", tool_input: { file_path: path } }
        } else if (tool === "skill") {
          const skill = args.id ?? args.name ?? args.skill

          if (typeof skill !== "string" || !skill) return
          payload = { tool_name: "Skill", tool_input: { skill } }
        } else if (tool === "bash") {
          const command = args.command

          if (typeof command !== "string" || !command || !BASH_READ.test(command)) return
          payload = { tool_name: "Bash", tool_input: { command }, cwd: workingDirectory(context, event) }
        } else {
          return
        }

        const identity = await sessionIdentity(context, sessions, event.sessionID)
        payload.session_id = identity.session

        if (identity.subagent) {
          payload.agent_id = identity.agentID
          payload.agent_type = typeof event.agent === "string" ? event.agent : ""
        }

        await runHook(payload)
      } catch {}
    })
  },
})
