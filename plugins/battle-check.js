// Re-prompts once when a PR opened this session has no reviewer
// dispatched against it. Ported from battle-check.sh, observing the create and
// the dispatch on the tool hooks instead of the Claude transcript.
//
// Best-effort port: the dispatch tool names and the bash result shape should be
// confirmed on a live session before trusting it.

import { execFile } from "node:child_process"
import { promisify } from "node:util"
import { Plugin } from "@opencode/plugin"

const run = promisify(execFile)

const REVIEWERS = new Set([
  "code-quality",
  "gdscript-conventions",
  "signals-lifecycle",
  "save-format-warden",
  "test-coverage",
  "godot-scene",
  "asset-pipeline",
  "ci-and-workflows",
  "docs-and-writing",
  "copy-reviewer",
  "devils-advocate",
  "repetition-reviewer",
])
const CREATE = /gh\s+pr\s+create/
const PR_URL = /github\.com\/shuck-dev\/volley\/pull\/(\d+)/

// A piped create leaves no URL in the output; the branch's PR is the fallback.
const HEAD_FLAG = /(?:--head|-H)[\s=]+["']?([^\s"']+)/
const REPO_FLAG = /(?:--repo|-R)[\s=]+["']?([^\s"']+)/

// Only the create's own --head names a branch; the session's cwd is not where the command ran.
async function branchPr(cwd, cmd) {
  try {
    const head = cmd.match(HEAD_FLAG)?.[1]?.replace(/^[^:]*:/, "")
    if (!head) return null

    const repo = cmd.match(REPO_FLAG)?.[1]
    const { stdout } = await run(
      "gh",
      ["pr", "list", ...(repo ? ["-R", repo] : []), "--head", head, "--state", "open", "--json", "number", "-q", ".[0].number"],
      { cwd, timeout: 5000 },
    )
    return /^\d+$/.test(stdout.trim()) ? Number(stdout.trim()) : null
  } catch {
    return null
  }
}

function mentions(brief, number) {
  return new RegExp("(^|[^0-9])" + number + "([^0-9]|$)").test(brief)
}

function reviewerDispatch(tool, input) {
  if (tool === "subagent" || tool === "task") {
    return REVIEWERS.has(input?.agent ?? input?.subagent_type)
  }

  if (tool === "swarm_dispatch") {
    const minions = Array.isArray(input?.minions) ? input.minions : []
    return minions.some((m) => REVIEWERS.has(m?.agent))
  }

  return false
}

export default Plugin.define({
  id: "battle-check",
  async setup(ctx) {
    const pending = new Map()

    function record(sessionID) {
      let entries = pending.get(sessionID)
      if (!entries) {
        entries = new Map()
        pending.set(sessionID, entries)
      }
      return entries
    }

    await ctx.tool.hook("execute.before", (event) => {
      if (!reviewerDispatch(event.tool, event.input)) return
      const entries = pending.get(event.sessionID)
      if (!entries) return

      const brief = JSON.stringify(event.input ?? "")
      for (const [number, entry] of entries) {
        if (mentions(brief, number)) entry.reviewed = true
      }
    })

    await ctx.tool.hook("execute.after", async (event) => {
      if (event.tool !== "bash" || event.status !== "completed") return
      const cmd = event.input?.command
      if (typeof cmd !== "string" || !CREATE.test(cmd)) return

      const content = event.result?.content
      const output = typeof content === "string" ? content : ""
      const match = output.match(PR_URL)
      const number = match ? Number(match[1]) : await branchPr(ctx.directory ?? process.cwd(), cmd)
      if (!number) return

      record(event.sessionID).set(number, { reviewed: false, reminded: false })
    })

    const controller = new AbortController()
    void (async () => {
      for await (const event of ctx.event.subscribe({ signal: controller.signal, types: ["session.idle"] })) {
        const sessionID = event.data?.sessionID
        const entries = sessionID ? pending.get(sessionID) : null
        if (!entries) continue

        for (const [number, entry] of entries) {
          if (entry.reviewed || entry.reminded) continue
          entry.reminded = true
          try {
            await ctx.session.prompt({
              sessionID,
              text: `battle-check: PR #${number} was opened this session with no reviewer dispatched against it. Run the battle before you stop: a main PR gets its path-matched reviewers; an off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer, the best path-matched one, code-quality when nothing narrower fits.`,
            })
          } catch {}
        }
      }
    })()

    return () => controller.abort()
  },
})
