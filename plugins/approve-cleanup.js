// Removes a PR's clean worktree after a successful bot-review APPROVE, ported from approve-cleanup.sh.
// It never blocks, so a parse failure, an unrelated command or a failed removal does nothing worse than report.
// The removal itself is scripts/pr/remove-pr-worktree.sh, shared with the Claude hook.

import { execFile } from "node:child_process"
import { fileURLToPath } from "node:url"
import { promisify } from "node:util"
import { Plugin } from "@opencode/plugin"

const run = promisify(execFile)

const REMOVE_SCRIPT = fileURLToPath(new URL("../scripts/pr/remove-pr-worktree.sh", import.meta.url))
const RUN_TIMEOUT_MS = 60000

// The body is free text that can quote the command, so its value is blanked before the command is read.
const BODY = /body=("[^"]*"|'[^']*'|\S*)/g
const WORKFLOW_RUN = /(^|[;&|(]|\n)\s*([A-Za-z_][A-Za-z0-9_]*=\S*\s+)*gh\s+workflow\s+run\s+bot-review\.yml(\s|$)/
const APPROVE = /(^|\s)event=["']?APPROVE([^A-Za-z_]|$)/
const PR_NUMBER = /(^|\s)pr=["']?(\d+)/

export function approvedPr(command) {
  const withoutBody = command.replace(BODY, "body=Q")

  if (!WORKFLOW_RUN.test(withoutBody) || !APPROVE.test(withoutBody)) return null

  return withoutBody.match(PR_NUMBER)?.[2] ?? null
}

export default Plugin.define({
  id: "approve-cleanup",
  async setup(context) {
    await context.tool.hook("execute.after", async (event) => {
      try {
        if (event.tool !== "bash" || event.status !== "completed") return
        const command = event.input?.command

        if (typeof command !== "string") return

        const prNumber = approvedPr(command)

        if (!prNumber) return

        let report
        try {
          const { stdout } = await run(REMOVE_SCRIPT, [prNumber], { timeout: RUN_TIMEOUT_MS })
          report = stdout.trim()
        } catch (error) {
          report = `${error.stdout ?? ""}${error.stderr ?? ""}`.trim() || "worktree: removal failed"
        }

        const result = event.result
        const content = typeof result?.content === "string" ? result.content : ""
        event.result = { ...result, content: `[approve-cleanup: PR #${prNumber} approved.\n${report}]\n` + content }
      } catch {}
    })
  },
})
