// Re-prompts once when a logic PR opened this session has no reviewer
// dispatched against it. Ported from battle-check.sh, observing the create and
// the dispatch on the tool hooks instead of the Claude transcript.
//
// Best-effort port: the dispatch tool names and the bash result shape should be
// confirmed on a live session before trusting it.

import { Plugin } from "@opencode/plugin"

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
  "devils-advocate",
  "repetition-reviewer",
])
const CONVENTIONAL = /\b(feat|fix|refactor|perf)(\([^)]*\))?!?:/
const CREATE = /gh\s+pr\s+create/
const PR_URL = /github\.com\/shuck-dev\/volley\/pull\/(\d+)/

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

    await ctx.tool.hook("execute.after", (event) => {
      if (event.tool !== "bash" || event.status !== "completed") return
      const cmd = event.input?.command
      if (typeof cmd !== "string" || !CREATE.test(cmd) || !CONVENTIONAL.test(cmd)) return

      const content = event.result?.content
      const output = typeof content === "string" ? content : ""
      const match = output.match(PR_URL)
      if (!match) return

      record(event.sessionID).set(Number(match[1]), { reviewed: false, reminded: false })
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
              text: `battle-check: PR #${number} was opened this session with no reviewer dispatched against it. Run the battle (dispatch at least one reviewer for this PR) before you stop.`,
            })
          } catch {}
        }
      }
    })()

    return () => controller.abort()
  },
})
