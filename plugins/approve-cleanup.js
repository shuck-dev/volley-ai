// Removes each approved PR's clean worktree after a successful bot-review APPROVE, ported from approve-cleanup.sh.
// It never blocks, so a parse failure, an unrelated command or a failed removal does nothing worse than report.
// The removal itself is scripts/pr/remove-pr-worktree.sh, shared with the Claude hook.

import { execFile } from "node:child_process"
import { fileURLToPath } from "node:url"
import { promisify } from "node:util"
import { Plugin } from "@opencode/plugin"

import { prependToResult } from "./lib/tool-result.js"

const run = promisify(execFile)

const REMOVE_SCRIPT = fileURLToPath(new URL("../scripts/pr/remove-pr-worktree.sh", import.meta.url))
const RUN_TIMEOUT_MS = 60000

// The Claude hook's parser, so the two read a command the same way.
const TARGETS_SCRIPT = fileURLToPath(new URL("../hooks/approve-targets.py", import.meta.url))

export async function approvedPrs(command) {
  // Nearly every bash call ends here, so Python only starts for one that names the workflow.
  if (!command.includes("bot-review.yml")) return []

  const parsing = run("python3", [TARGETS_SCRIPT], { timeout: RUN_TIMEOUT_MS })
  parsing.child.stdin.end(command)
  const { stdout } = await parsing

  return stdout.split("\n").filter(Boolean)
}

async function removeWorktree(prNumber) {
  try {
    const { stdout } = await run(REMOVE_SCRIPT, [prNumber], { timeout: RUN_TIMEOUT_MS })

    return stdout.trim()
  } catch (error) {
    return `${error.stdout ?? ""}${error.stderr ?? ""}`.trim() || "worktree: removal failed"
  }
}

export default Plugin.define({
  id: "approve-cleanup",
  async setup(context) {
    await context.tool.hook("execute.after", async (event) => {
      try {
        if (event.tool !== "bash" || event.status !== "completed") return
        const command = event.input?.command

        if (typeof command !== "string") return

        const reports = []

        for (const prNumber of await approvedPrs(command)) {
          reports.push(`approve-cleanup: PR #${prNumber} approved.\n${await removeWorktree(prNumber)}`)
        }

        if (reports.length > 0) prependToResult(event, `[${reports.join("\n")}]\n`)
      } catch {}
    })
  },
})
