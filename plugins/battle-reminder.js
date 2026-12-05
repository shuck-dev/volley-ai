// Tells the dispatcher to battle a PR the moment `gh pr create` succeeds. Ported from
// battle-reminder.sh. Never blocks: a parse failure or an unrelated command does nothing.
//
// The injection shape mirrors injection-guard.js: the reminder is prepended to the
// bash result the agent reads.

import { execFile } from "node:child_process"
import { promisify } from "node:util"
import { Plugin } from "@opencode/plugin"

const run = promisify(execFile)

// gh must sit where a command starts, so `echo "gh pr create"` or a grep for it stays quiet.
const CREATE = /(^|[;&|(]|\n)\s*([A-Za-z_][A-Za-z0-9_]*=\S*\s+)*gh\s+pr\s+create(\s|$)/
const PR_URL = /github\.com\/[^/\s"]+\/[^/\s"]+\/pull\/(\d+)/g

const HEAD_FLAG = /(?:--head|-H)[\s=]+["']?([^\s"']+)/

// The create's own --head names the branch; else the tree's current branch. Only an open PR counts.
async function branchPr(cwd, cmd) {
  try {
    let head = cmd.match(HEAD_FLAG)?.[1]?.replace(/^[^:]*:/, "")
    if (!head) {
      const { stdout } = await run("git", ["branch", "--show-current"], { cwd, timeout: 5000 })
      head = stdout.trim()
    }
    if (!head) return null

    const { stdout } = await run(
      "gh",
      ["pr", "list", "--head", head, "--state", "open", "--json", "number", "-q", ".[0].number"],
      { cwd, timeout: 5000 },
    )
    return /^\d+$/.test(stdout.trim()) ? String(stdout.trim()) : null
  } catch {
    return null
  }
}

export default Plugin.define({
  id: "battle-reminder",
  async setup(ctx) {
    await ctx.tool.hook("execute.after", async (event) => {
      try {
        if (event.tool !== "bash" || event.status !== "completed") return
        const cmd = event.input?.command
        if (typeof cmd !== "string" || !CREATE.test(cmd)) return

        const result = event.result
        const content = typeof result?.content === "string" ? result.content : ""
        const urls = [...content.matchAll(PR_URL)]
        const number = urls.length ? urls[urls.length - 1][1] : await branchPr(ctx.directory ?? process.cwd(), cmd)
        const subject = number ? `PR #${number}` : "the PR just opened"

        const reminder =
          `[battle-reminder: ${subject} was just opened. Load the battle skill and battle it now, ` +
          `before ending the turn. A main PR gets its path-matched reviewers, an off-main logic PR ` +
          `gets one code-quality reviewer, and a pure sweep or boilerplate PR is Josh to review: say so and why.]\n`

        event.result = { ...result, content: reminder + content }
      } catch {}
    })
  },
})
